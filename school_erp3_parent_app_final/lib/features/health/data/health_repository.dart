import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';

class HealthRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<Map<String, dynamic>> getHealthRecords({
    required int studentId,
  }) async {
    final response = await _apiClient.dio.get(
      '/parent/health',
      queryParameters: {
        'student_id': studentId,
      },
    );
    return ResponseParser.asMap(response);
  }
}
