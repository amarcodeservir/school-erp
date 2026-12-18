import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';

class CommunicationHistoryRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<Map<String, dynamic>> getCommunicationHistory({
    required int studentId,
    required String channel,
    int page = 1,
  }) async {
    final response = await _apiClient.dio.get(
      '/parent/communication-history',
      queryParameters: {
        'student_id': studentId,
        'channel': channel,
        'page': page,
      },
    );
    return ResponseParser.asMap(response);
  }
}
