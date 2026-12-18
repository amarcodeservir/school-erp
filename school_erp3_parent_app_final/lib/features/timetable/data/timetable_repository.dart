import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';
import '../../../core/error/error_handler.dart';

class TimetableRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<Map<String, dynamic>> getTimetable({required int studentId}) async {
    try {
      final response = await _apiClient.dio.get(
        '/parent/timetable',
        queryParameters: {'student_id': studentId},
      );

      // asMap throws a typed AppException if the body isn't JSON (e.g. an HTML
      // crash page). Once we know it's a valid object, a non-Map `data` (e.g. an
      // empty list when no timetable is set) is treated gracefully as "empty".
      final body = ResponseParser.asMap(response);
      final responseData = body['data'];

      if (responseData is Map<String, dynamic>) {
        return responseData;
      }
      // Server sent an empty list [] or anything else -> show the
      // "Timetable has not been set" empty state instead of crashing.
      return {};
    } catch (e, stackTrace) {
      throw ErrorHandler.handle(e, stackTrace);
    }
  }
}
