import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';

class ProfileRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<Map<String, dynamic>> getStudentProfile({required int studentId}) async {
    final response = await _apiClient.dio.get(
      '/parent/profile',
      queryParameters: {'student_id': studentId},
    );
    return ResponseParser.dataMap(response);
  }
}
