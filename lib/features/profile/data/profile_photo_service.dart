import 'dart:io';

import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';

class ProfilePhotoService {
  final Dio _dio = ApiClient.instance.dio;

  Future<Map<String, dynamic>> uploadPhoto(File file) async {
  final extension = file.path.split('.').last.toLowerCase();

  if (!['jpg', 'jpeg', 'png'].contains(extension)) {
    throw Exception('Format accepté : JPG, JPEG ou PNG.');
  }

  if (await file.length() > 2 * 1024 * 1024) {
    throw Exception('La photo ne doit pas dépasser 2 Mo.');
  }

  final formData = FormData.fromMap({
    'file': await MultipartFile.fromFile(
      file.path,
      filename: 'profile_photo.$extension',
    ),
  });

  try {
    final response = await _dio.post(
      ApiEndpoints.employeePhoto,
      data: formData,
    );

    return Map<String, dynamic>.from(response.data);
  } on DioException catch (e) {
    final data = e.response?.data;

    if (data is Map && data['message'] != null) {
      throw Exception(data['message'].toString());
    }

    throw Exception('Impossible d’envoyer la photo.');
  }
}
}
