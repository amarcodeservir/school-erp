import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';

class SchoolVisitRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<Map<String, dynamic>> getVisits({
    required int studentId,
  }) async {
    final response = await _apiClient.dio.get(
      '/parent/visits',
      queryParameters: {
        'student_id': studentId,
      },
    );
    return ResponseParser.asMap(response);
  }

  Future<Map<String, dynamic>> scheduleVisit({
    required int studentId,
    required String visitorName,
    required String relation,
    required String? phone,
    required String purpose,
    required String appointmentDatetime,
    required String? personToMeet,
  }) async {
    final response = await _apiClient.dio.post(
      '/parent/visits',
      data: {
        'student_id': studentId,
        'visitor_name': visitorName,
        'relation': relation,
        'phone': phone,
        'purpose': purpose,
        'appointment_datetime': appointmentDatetime,
        'person_to_meet': personToMeet,
      },
    );
    return ResponseParser.asMap(response);
  }
}
