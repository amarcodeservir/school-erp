import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';

class DashboardRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<List<dynamic>> getChildren() async {
    final response = await _apiClient.dio.get('/parent/children');
    return ResponseParser.dataList(response);
  }

  Future<Map<String, dynamic>> getDashboardData(int studentId) async {
    final response = await _apiClient.dio.get(
      '/parent/dashboard',
      queryParameters: {'student_id': studentId},
    );
    return ResponseParser.dataMap(response);
  }
}
