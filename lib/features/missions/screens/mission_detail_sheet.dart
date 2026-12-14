import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../data/mission_service.dart';
import '../models/mission_model.dart';
import '../screens/mission_qr_scanner_screen.dart';
import 'dart:async';

class MissionDetailSheet extends StatefulWidget {
  final MissionModel mission;
  final Future<void> Function()? onUpdated;
  final Future<void> Function()? onOpened;

  const MissionDetailSheet({
    super.key,
    required this.mission,
    this.onUpdated,
    this.onOpened,
  });

  @override
  State<MissionDetailSheet> createState() => _MissionDetailSheetState();
}

class _MissionDetailSheetState extends State<MissionDetailSheet> {
  final MissionService _service = MissionService();
  final TextEditingController _commentController = TextEditingController();
  final TextEditingController _hoursController = TextEditingController();

  String _declineReason = 'UNAVAILABLE';
  bool _isLoading = false;
  bool _hasClockedIn = false;
  bool _hasClockedOut = false;

  String get _status => widget.mission.status.trim().toLowerCase();

  bool get _isProposed =>
      _status == 'nouvelle' || _status == 'proposée' || _status == 'proposee';

  bool get _isAccepted => _status == 'acceptée' || _status == 'acceptee';

  bool get _isStarted => _status == 'en cours' || _status == 'en_cours';

  bool get _isCompleted => _status == 'terminée' || _status == 'terminee';
  String? _feedbackMessage;
  bool _feedbackIsError = false;
  bool _actionCompleted = false;

  Timer? _startAvailabilityTimer;

  DateTime get _missionStart {
    final parts = widget.mission.start.split(':');

    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final second = parts.length > 2 ? int.tryParse(parts[2]) ?? 0 : 0;

    return DateTime(
      widget.mission.date.year,
      widget.mission.date.month,
      widget.mission.date.day,
      hour,
      minute,
      second,
    );
  }

  DateTime get _missionEnd {
    final parts = widget.mission.end.split(':');

    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final second = parts.length > 2 ? int.tryParse(parts[2]) ?? 0 : 0;

    return DateTime(
      widget.mission.date.year,
      widget.mission.date.month,
      widget.mission.date.day,
      hour,
      minute,
      second,
    );
  }

  DateTime get _startAvailableAt =>
      _missionStart.subtract(const Duration(minutes: 5));

  bool get _canStart =>
      _isAccepted && !DateTime.now().isBefore(_startAvailableAt);

  DateTime get _endAvailableAt =>
      _missionEnd.subtract(const Duration(minutes: 5));

  bool get _canClockOut =>
      (_hasClockedIn || _isStarted) &&
      !_hasClockedOut &&
      !_isCompleted &&
      !DateTime.now().isBefore(_endAvailableAt);

  Duration get _remainingBeforeEnd {
    final remaining = _endAvailableAt.difference(DateTime.now());

    return remaining.isNegative ? Duration.zero : remaining;
  }

  Duration get _remainingBeforeStart {
    final remaining = _startAvailableAt.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  @override
  void dispose() {
    _startAvailabilityTimer?.cancel();
    _commentController.dispose();
    _hoursController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _hasClockedIn = widget.mission.hasClockedIn || _isStarted;
    _hasClockedOut = widget.mission.hasClockedOut || _isCompleted;

    _startAvailabilityTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        setState(() {});
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      try {
        await widget.onOpened?.call();
      } catch (_) {
        // Une erreur de notification ne bloque pas l'ouverture.
      }
    });
  }

  void _showFeedback(String message, {bool isError = false}) {
    if (!mounted) return;

    setState(() {
      _feedbackMessage = message;
      _feedbackIsError = isError;
    });
  }

  String _formatDate(DateTime date) {
    const months = [
      'janvier',
      'février',
      'mars',
      'avril',
      'mai',
      'juin',
      'juillet',
      'août',
      'septembre',
      'octobre',
      'novembre',
      'décembre',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _runAction(
    Future<void> Function() action, {
    required String successMessage,
  }) async {
    if (_isLoading || _actionCompleted) return;

    setState(() {
      _isLoading = true;
      _feedbackMessage = null;
    });

    try {
      await action();

      if (!mounted) return;

      setState(() {
        _actionCompleted = true;
      });

      _showFeedback(successMessage);

      await widget.onUpdated?.call();
    } catch (e) {
      if (!mounted) return;

      _showFeedback(
        e.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Retour'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );

    return result == true;
  }

  Future<void> _accept() async {
    final confirmed = await _confirm(
      title: 'Accepter cette mission ?',
      message: 'Confirmez-vous votre disponibilité pour cette mission ?',
      confirmLabel: 'Accepter',
    );

    if (!confirmed || !mounted) return;

    await _runAction(
      () => _service.acceptMission(widget.mission.id),
      successMessage: 'Mission acceptée.',
    );
  }

  Future<void> _decline() async {
    _commentController.clear();
    _declineReason = 'UNAVAILABLE';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Décliner la proposition'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Pourquoi déclinez-vous cette mission ?'),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _declineReason,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Motif',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'UNAVAILABLE',
                      child: Text('Indisponible'),
                    ),
                    DropdownMenuItem(
                      value: 'SCHEDULE_CONFLICT',
                      child: Text('Conflit d’horaires'),
                    ),
                    DropdownMenuItem(
                      value: 'OTHER',
                      child: Text('Autre motif'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() {
                        _declineReason = value;
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _commentController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Commentaire (facultatif)',
                    hintText: 'Précisez votre motif...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Retour'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Décliner'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    await _runAction(
      () => _service.declineMission(
        reference: widget.mission.id,
        reason: _declineReason,
        comment: _commentController.text,
      ),
      successMessage: 'Proposition déclinée.',
    );
  }

  // Future<void> _cancel() async {
  //   // Vérification locale avant la confirmation.
  //   if (!_canCancel) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       const SnackBar(
  //         content: Text(
  //           'L’annulation est possible uniquement plus de 24 h avant le début.',
  //         ),
  //       ),
  //     );
  //     return;
  //   }

  //   final confirmed = await _confirm(
  //     title: 'Annuler cette mission ?',
  //     message: 'Cette action annulera votre mission. Voulez-vous continuer ?',
  //     confirmLabel: 'Annuler la mission',
  //   );

  //   if (!confirmed || !mounted) return;

  //   await _runAction(
  //     () => _service.cancelMission(widget.mission.id),
  //     successMessage: 'Mission annulée.',
  //   );
  // }
  Future<String?> _scanQrCode() async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const MissionQrScannerScreen()),
    );

    if (result == null || result.isEmpty) {
      debugPrint('Aucun QR Token reçu');
      return null;
    }

    debugPrint('QR TOKEN REÇU DANS MISSION DETAIL : $result');

    return result;
  }

  Future<void> _start() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _feedbackMessage = null;
    });

    try {
      debugPrint('========== DEBUT POINTAGE ENTREE ==========');

      final qrToken = await _scanQrCode();

      if (!mounted) return;

      if (qrToken == null) {
        debugPrint('POINTAGE ANNULE : aucun token');
        return;
      }

      debugPrint('TOKEN RECU : $qrToken');
      debugPrint('MISSION ID : ${widget.mission.id}');
      debugPrint('ENVOI DE LA REQUETE START...');

      await _service.startMission(
        reference: widget.mission.id,
        qrToken: qrToken,
      );

      debugPrint('POINTAGE ENTREE REUSSI');

      if (!mounted) return;

      setState(() {
        _hasClockedIn = true;
      });

      _showFeedback('Pointage d’entrée enregistré avec succès.');

      try {
        await widget.onUpdated?.call();
      } catch (e) {
        debugPrint('Erreur actualisation missions : $e');
      }
    } catch (e, stackTrace) {
      debugPrint('ERREUR POINTAGE ENTREE : $e');
      debugPrint('$stackTrace');

      if (!mounted) return;

      _showFeedback(
        e.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _submitHours() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _feedbackMessage = null;
    });

    try {
      debugPrint('========== DEBUT POINTAGE SORTIE ==========');

      final qrToken = await _scanQrCode();

      if (!mounted) return;

      if (qrToken == null) {
        debugPrint('POINTAGE SORTIE ANNULE : aucun token');
        return;
      }

      await _service.submitMissionHours(
        reference: widget.mission.id,
        qrToken: qrToken,
      );

      debugPrint('POINTAGE SORTIE REUSSI');

      if (!mounted) return;

      setState(() {
        _hasClockedOut = true;
      });

      _showFeedback('Pointage de sortie enregistré avec succès.');

      try {
        await widget.onUpdated?.call();
      } catch (e) {
        debugPrint('Erreur actualisation missions : $e');
      }
    } catch (e, stackTrace) {
      debugPrint('ERREUR POINTAGE SORTIE : $e');
      debugPrint('$stackTrace');

      if (!mounted) return;

      _showFeedback(
        e.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildFeedback() {
    if (_feedbackMessage == null) {
      return const SizedBox.shrink();
    }

    final color = _feedbackIsError ? AppColors.red : Colors.green;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _feedbackIsError ? Icons.error_outline : Icons.check_circle_outline,
            color: color,
            size: 21,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _feedbackMessage!,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          InkWell(
            onTap: () {
              setState(() {
                _feedbackMessage = null;
              });
            },
            child: Icon(Icons.close, size: 17, color: color),
          ),
        ],
      ),
    );
  }

  Widget _infoTile(
    IconData icon,
    String label,
    String value, {
    required Color iconBackground,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F6FA),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required VoidCallback onPressed,
    required IconData icon,
    Color? background,
    Color foreground = Colors.white,
    bool outlined = false,
    bool enabled = true,
  }) {
    if (outlined) {
      return OutlinedButton.icon(
        onPressed: _isLoading || !enabled ? null : onPressed,
        icon: Icon(icon, size: 17),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      );
    }

    return ElevatedButton.icon(
      onPressed: _isLoading || !enabled ? null : onPressed,
      icon: Icon(icon, size: 17),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: background ?? AppColors.navy,
        foregroundColor: foreground,
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
    );
  }

  Widget _buildActions() {
    // 1. Pointage de sortie déjà effectué
    if (_hasClockedOut || _isCompleted) {
      return _actionButton(
        label: 'Pointage déjà effectué',
        icon: Icons.check_circle,
        background: Colors.grey.shade300,
        foreground: Colors.grey.shade700,
        enabled: false,
        onPressed: () {},
      );
    }

    // 2. Pointage d'entrée effectué : scanner pour la sortie
    // 2. Pointage d'entrée effectué : disponibilité du pointage de sortie
    if (_hasClockedIn || _isStarted) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _actionButton(
            label: _canClockOut
                ? 'Scanner le QR Code pour la sortie'
                : 'Disponible dans ${_remainingBeforeEnd.inHours}h '
                      '${_remainingBeforeEnd.inMinutes.remainder(60)}min',
            icon: Icons.qr_code_scanner,
            background: AppColors.orange,
            enabled: _canClockOut,
            onPressed: _submitHours,
          ),

          if (!_canClockOut) ...[
            const SizedBox(height: 8),
            const Text(
              'Le pointage de sortie sera disponible 5 minutes '
              'avant la fin de votre mission.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
        ],
      );
    }

    // 3. Nouvelle proposition
    if (_isProposed) {
      return Row(
        children: [
          Expanded(
            child: _actionButton(
              label: 'Décliner',
              icon: Icons.close,
              outlined: true,
              onPressed: _decline,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _actionButton(
              label: 'Accepter',
              icon: Icons.check,
              background: AppColors.navy,
              onPressed: _accept,
            ),
          ),
        ],
      );
    }

    // 4. Mission acceptée : scanner pour l'entrée
    if (_isAccepted) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _actionButton(
            label: _canStart
                ? 'Scanner le QR Code pour l’entrée'
                : 'Disponible dans ${_remainingBeforeStart.inHours}h '
                      '${_remainingBeforeStart.inMinutes.remainder(60)}min',
            icon: Icons.qr_code_scanner,
            background: AppColors.navy,
            enabled: _canStart,
            onPressed: _start,
          ),
          if (!_canStart) ...[
            const SizedBox(height: 8),
            const Text(
              'Le pointage sera disponible 5 minutes avant '
              'le début de votre mission.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
        ],
      );
    }

    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final mission = widget.mission;

    final statusLabel = _isStarted
        ? 'Mission en cours'
        : _isAccepted
        ? 'Mission acceptée'
        : _isProposed
        ? 'Nouvelle proposition'
        : _isCompleted
        ? 'Mission terminée'
        : 'Détail de la mission';

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE2E5EC),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    statusLabel.toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.orange,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lightBlue,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    mission.status,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.navy,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Text(
                    mission.clientShort.isNotEmpty ? mission.clientShort : 'AY',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mission.role,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        mission.client,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _infoTile(
                            Icons.calendar_month_outlined,
                            'Date',
                            _formatDate(mission.date),
                            iconBackground: const Color(0xFFFFEAC7),
                            iconColor: AppColors.orange,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _infoTile(
                            Icons.access_time,
                            'Horaires',
                            '${mission.start} — ${mission.end}',
                            iconBackground: const Color(0xFFDCE7FF),
                            iconColor: AppColors.navy,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _infoTile(
                            Icons.work_outline,
                            'Durée prévue',
                            '${mission.duration} heures',
                            iconBackground: const Color(0xFFDCE7FF),
                            iconColor: AppColors.navy,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _infoTile(
                            Icons.location_on_outlined,
                            'Adresse',
                            mission.address.isEmpty
                                ? 'Non renseignée'
                                : mission.address,
                            iconBackground: const Color(0xFFFFEAC7),
                            iconColor: AppColors.orange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.lightBlue,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline, color: AppColors.navy),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  statusLabel,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.navy,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  mission.instructions?.trim().isNotEmpty ==
                                          true
                                      ? mission.instructions!
                                      : _isStarted
                                      ? 'Renseignez les heures réellement effectuées après votre intervention.'
                                      : _isAccepted
                                      ? 'Votre mission est confirmée. Consultez les horaires et l’adresse avant votre intervention.'
                                      : _isProposed
                                      ? 'Consultez les informations de cette mission avant de répondre à la proposition.'
                                      : 'Consultez les informations de votre mission.',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Messages de validation et d'erreur
                    _buildFeedback(),

                    const SizedBox(height: 18),

                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(),
                      )
                    else if (!_actionCompleted)
                      _buildActions(),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _isLoading
                            ? null
                            : () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 46),
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: const Text('Fermer'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
