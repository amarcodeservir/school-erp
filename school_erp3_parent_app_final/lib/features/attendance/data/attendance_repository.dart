import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';
import '../../../core/error/error_handler.dart';

class AttendanceRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<Map<String, dynamic>> getAttendance({
    required int studentId,
    required int month,
    required int year,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/parent/attendance',
        queryParameters: {
          'student_id': studentId,
          'month': month,
          'year': year,
        },
      );
      return ResponseParser.dataMap(response);
    } catch (e, stackTrace) {
      throw ErrorHandler.handle(e, stackTrace);
    }
  }
}
