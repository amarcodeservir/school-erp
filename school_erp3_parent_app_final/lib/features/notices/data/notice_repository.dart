// lib/features/notices/data/notice_repository.dart
import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';
import '../../../core/error/error_handler.dart';
import 'models/notice.dart'; // <<< Import the new model

class NoticeRepository {
  final ApiClient _apiClient = ApiClient.instance;

  // The method now returns a List of Notice models
  Future<List<Notice>> getNotices({required int studentId}) async {
    try {
      final response = await _apiClient.dio.get(
        '/parent/notices',
        queryParameters: {'student_id': studentId},
      );
      // The response is paginated, so we access the 'data' key
      return ResponseParser.dataList(response)
          .map((e) => Notice.fromJson(e))
          .toList();
    } catch (e, stackTrace) {
      throw ErrorHandler.handle(e, stackTrace);
    }
  }

  /// The single active "News Alert" popup notice for the child, or null.
  Future<Notice?> getPopupNotice({required int studentId}) async {
    try {
      final response = await _apiClient.dio.get(
        '/parent/notices/popup',
        queryParameters: {'student_id': studentId},
      );
      final data = ResponseParser.dataField(response);
      if (data is Map) {
        return Notice.fromJson(Map<String, dynamic>.from(data));
      }
      return null;
    } catch (e, stackTrace) {
      throw ErrorHandler.handle(e, stackTrace);
    }
  }
}