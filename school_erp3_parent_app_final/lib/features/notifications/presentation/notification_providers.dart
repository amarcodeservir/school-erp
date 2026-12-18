import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/notification_repository.dart';
import '../data/models/app_notification.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository();
});

/// The notification inbox (first page) for the logged-in user.
final notificationsProvider =
    FutureProvider.autoDispose<NotificationPage>((ref) async {
  return ref.watch(notificationRepositoryProvider).getNotifications();
});

/// Unread count for the dashboard bell badge. Kept separate + lightweight so
/// the header can watch it without loading the full inbox. Invalidate it after
/// reading/marking notifications to refresh the badge.
final unreadNotificationCountProvider =
    FutureProvider.autoDispose<int>((ref) async {
  return ref.watch(notificationRepositoryProvider).getUnreadCount();
});
