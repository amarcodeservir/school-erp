/// A single in-app notification from the school (notice, broadcast, etc.).
class AppNotification {
  final String id;
  final String type;
  final String title;
  final String body;
  final String? icon;
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime? createdAt;
  final String createdAtHuman;

  AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.icon,
    required this.data,
    required this.isRead,
    required this.createdAt,
    required this.createdAtHuman,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'].toString(),
      type: (json['type'] ?? 'general').toString(),
      title: (json['title'] ?? 'Notification').toString(),
      body: (json['body'] ?? '').toString(),
      icon: json['icon']?.toString(),
      data: json['data'] is Map
          ? Map<String, dynamic>.from(json['data'] as Map)
          : <String, dynamic>{},
      isRead: json['is_read'] == true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      createdAtHuman: (json['created_at_human'] ?? '').toString(),
    );
  }
}

/// One page of notifications plus paging + unread metadata.
class NotificationPage {
  final List<AppNotification> items;
  final int currentPage;
  final int lastPage;
  final int unreadCount;

  NotificationPage({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.unreadCount,
  });
}
