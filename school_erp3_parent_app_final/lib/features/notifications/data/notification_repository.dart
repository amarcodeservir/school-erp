import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';
import '../../../core/error/error_handler.dart';
import 'models/app_notification.dart';

/// Data access for the in-app Notification Center.
///
/// Follows the reference repository pattern: every call funnels failures
/// through [ErrorHandler.handle] so callers only ever see typed `AppException`s.
class NotificationRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<NotificationPage> getNotifications({int page = 1}) async {
    try {
      final response = await _apiClient.dio.get(
        '/parent/notifications',
        queryParameters: {'page': page},
      );
      final body = ResponseParser.asMap(response);
      final items = ResponseParser.dataMapList(response)
          .map(AppNotification.fromJson)
          .toList();
      final meta = body['meta'] is Map
          ? Map<String, dynamic>.from(body['meta'] as Map)
          : const <String, dynamic>{};

      return NotificationPage(
        items: items,
        currentPage: (meta['current_page'] ?? 1) as int,
        lastPage: (meta['last_page'] ?? 1) as int,
        unreadCount: (body['unread_count'] ?? 0) as int,
      );
    } catch (error, stackTrace) {
      throw ErrorHandler.handle(error, stackTrace);
    }
  }

  Future<int> getUnreadCount() async {
    try {
      final response =
          await _apiClient.dio.get('/parent/notifications/unread-count');
      final body = ResponseParser.asMap(response);
      return (body['count'] ?? 0) as int;
    } catch (error, stackTrace) {
      throw ErrorHandler.handle(error, stackTrace);
    }
  }

  Future<void> markRead(String id) async {
    try {
      await _apiClient.dio.post('/parent/notifications/$id/read');
    } catch (error, stackTrace) {
      throw ErrorHandler.handle(error, stackTrace);
    }
  }

  Future<void> markAllRead() async {
    try {
      await _apiClient.dio.post('/parent/notifications/read-all');
    } catch (error, stackTrace) {
      throw ErrorHandler.handle(error, stackTrace);
    }
  }
}
