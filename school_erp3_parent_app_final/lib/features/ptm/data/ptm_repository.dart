// lib/features/ptm/data/ptm_repository.dart
import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';
import '../../../core/error/error_handler.dart';
import 'models/ptm_models.dart';

/// Data access for Parent–Teacher Meetings.
///
/// Every call is wrapped so that *any* failure — Dio errors, bad response
/// shapes, parse/cast errors — is funnelled through [ErrorHandler.handle] and
/// re-thrown as a typed `AppException`. Controllers and screens therefore only
/// ever see normalized, user-safe errors. This is the reference pattern the
/// other feature repositories should adopt.
class PtmRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<List<PtmMeetingListItem>> getMeetings({required int studentId}) async {
    try {
      final response = await _apiClient.dio.get(
        '/parent/ptm',
        queryParameters: {'student_id': studentId},
      );
      return ResponseParser.dataMapList(response)
          .map(PtmMeetingListItem.fromJson)
          .toList();
    } catch (error, stackTrace) {
      throw ErrorHandler.handle(error, stackTrace);
    }
  }

  Future<PtmMeetingDetail> getMeetingDetail({
    required int studentId,
    required int meetingId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/parent/ptm/$meetingId',
        queryParameters: {'student_id': studentId},
      );
      return PtmMeetingDetail.fromJson(ResponseParser.dataMap(response));
    } catch (error, stackTrace) {
      throw ErrorHandler.handle(error, stackTrace);
    }
  }

  Future<String> submitFeedback({
    required int studentId,
    required int meetingId,
    int? rating,
    String? comments,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/parent/ptm/$meetingId/feedback',
        data: {
          'student_id': studentId,
          'rating': rating,
          'comments': comments,
        },
      );
      final body = ResponseParser.asMap(response);
      return (body['message'] ?? 'Feedback submitted.').toString();
    } catch (error, stackTrace) {
      throw ErrorHandler.handle(error, stackTrace);
    }
  }
}
