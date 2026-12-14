import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../auth/providers/auth_provider.dart';
import 'personal_information_screen.dart';
import 'preferences_screen.dart';
import 'skills_screen.dart';
import 'package:file_picker/file_picker.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.user;

    final firstName = user?.firstName ?? '';
    final lastName = user?.lastName ?? '';

    final displayName = user?.fullName.isNotEmpty == true
        ? user!.fullName
        : 'Mon profil';

    final initials =
        ((firstName.isNotEmpty ? firstName[0] : '') +
                (lastName.isNotEmpty ? lastName[0] : ''))
            .toUpperCase();

    // Photo reçue depuis l'API sous forme data:image/...;base64,...
    ImageProvider? profileImage;

    final photoDataUrl = authProvider.profilePhotoDataUrl;

    if (photoDataUrl != null && photoDataUrl.contains(',')) {
      try {
        final imageBytes = base64Decode(photoDataUrl.split(',').last);
        profileImage = MemoryImage(imageBytes);
      } catch (_) {
        profileImage = null;
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: const Text(
          'Mon profil',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF202124),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // En-tête du profil
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                // Avatar avec bouton de modification
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: const Color(0xFFE8F0FE),
                      backgroundImage: profileImage,
                      child: profileImage == null
                          ? Text(
                              initials.isEmpty ? 'AY' : initials,
                              style: const TextStyle(
                                color: Color(0xFF2457C5),
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                    ),

                    Positioned(
                      right: -3,
                      bottom: -3,
                      child: Material(
                        color: const Color(0xFF2457C5),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: authProvider.isUploadingPhoto
                              ? null
                              : () => _pickAndUploadPhoto(context),
                          child: const Padding(
                            padding: EdgeInsets.all(7),
                            child: Icon(
                              Icons.camera_alt,
                              size: 15,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(width: 16),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        user?.email ?? '',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        user?.role ?? 'Utilisateur',
                        style: const TextStyle(
                          color: Color(0xFF2457C5),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),

          const Text(
            'Mon compte',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),

          _menuItem(
            context,
            icon: Icons.person_outline,
            title: 'Informations personnelles',
            subtitle: 'Modifier mon nom et mon téléphone',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PersonalInformationScreen(),
                ),
              );
            },
          ),

          _menuItem(
            context,
            icon: Icons.work_outline,
            title: 'Compétences et métiers',
            subtitle: 'Consulter mes compétences',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SkillsScreen()),
              );
            },
          ),

          _menuItem(
            context,
            icon: Icons.settings_outlined,
            title: 'Préférences',
            subtitle: 'Gérer les préférences de l’application',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PreferencesScreen()),
              );
            },
          ),

          const SizedBox(height: 25),

          // Déconnexion
          OutlinedButton.icon(
            onPressed: () => _confirmLogout(context),
            icon: const Icon(Icons.logout, color: Colors.red),
            label: const Text(
              'Se déconnecter',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 15),
              side: const BorderSide(color: Colors.redAccent),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Sélection et envoi de la photo
  Future<void> _pickAndUploadPhoto(BuildContext context) async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png'],
        withData: false,
      );

      if (result == null || result.files.isEmpty) return;

      final selectedFile = result.files.single;

      if (selectedFile.path == null) {
        _showMessage(context, 'Impossible de lire le fichier sélectionné.');
        return;
      }

      final file = File(selectedFile.path!);
      final extension = selectedFile.extension?.toLowerCase();

      // Vérification du format
      if (!['jpg', 'jpeg', 'png'].contains(extension)) {
        _showMessage(
          context,
          'Format non autorisé. Choisissez une image JPG ou PNG.',
        );
        return;
      }

      // Vérification de la taille : 2 Mo maximum
      final fileSize = await file.length();

      if (fileSize > 2 * 1024 * 1024) {
        if (context.mounted) {
          _showMessage(context, 'La photo ne doit pas dépasser 2 Mo.');
        }
        return;
      }

      if (!context.mounted) return;

      // Aperçu et confirmation
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return Consumer<AuthProvider>(
            builder: (context, provider, child) {
              return AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                title: const Text(
                  'Modifier ma photo',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(100),
                      child: Image.file(
                        file,
                        width: 150,
                        height: 150,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 15),
                    const Text(
                      'Souhaitez-vous utiliser cette photo pour votre profil ?',
                      textAlign: TextAlign.center,
                    ),
                    if (provider.isUploadingPhoto) ...[
                      const SizedBox(height: 20),
                      const CircularProgressIndicator(),
                      const SizedBox(height: 10),
                      const Text(
                        'Envoi de la photo...',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: provider.isUploadingPhoto
                        ? null
                        : () => Navigator.pop(dialogContext),
                    child: const Text('Annuler'),
                  ),
                  FilledButton(
                    onPressed: provider.isUploadingPhoto
                        ? null
                        : () async {
                            final success = await provider.uploadProfilePhoto(
                              file,
                            );

                            if (!dialogContext.mounted) return;

                            if (success) {
                              Navigator.pop(dialogContext);

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Photo de profil mise à jour avec succès.',
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            } else {
                              final message =
                                  provider.errorMessage ??
                                  'Impossible de modifier la photo.';

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(message),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                    child: const Text('Confirmer'),
                  ),
                ],
              );
            },
          );
        },
      );
    } catch (e) {
      if (context.mounted) {
        _showMessage(context, 'Erreur : $e');
      }
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _menuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F4FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: const Color(0xFF2457C5)),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text(
          'Voulez-vous vraiment vous déconnecter de votre compte ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !context.mounted) return;

    final authProvider = context.read<AuthProvider>();

    try {
      await authProvider.logout();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la déconnexion : $e')),
        );
      }
      return;
    }

    if (!context.mounted) return;

    context.go('/login');
  }
}
