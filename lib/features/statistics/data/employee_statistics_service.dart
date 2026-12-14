
import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import '../models/employee_statistics_model.dart';

class EmployeeStatisticsService {
  final Dio _dio = ApiClient.instance.dio;

  Future<EmployeeStatistics> getStatistics({
    required String period,
    required String referenceDate,
  }) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.employeeStatistics,
        queryParameters: {
          'period': period,
          'referenceDate': referenceDate,
        },
      );

      if (response.data is! Map) {
        throw Exception('Réponse des statistiques invalide.');
      }

      return EmployeeStatistics.fromJson(
        Map<String, dynamic>.from(response.data),
      );
    } on DioException catch (e) {
      final data = e.response?.data;

      if (data is Map && data['message'] != null) {
        final message = data['message'];
        throw Exception(
          message is List ? message.join(', ') : message.toString(),
        );
      }

      if (e.response == null) {
        throw Exception('Impossible de contacter le serveur.');
      }

      throw Exception('Erreur lors du chargement des statistiques.');
    }
  }
}
