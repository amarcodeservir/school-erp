class Notice {
  final int id;
  final String title;
  // 1. Change the type from String to DateTime
  final DateTime publishedAt;
  final String contentHtml;
  final String contentPreview;
  final String priority; // normal | high | urgent
  final bool isPopup;

  Notice({
    required this.id,
    required this.title,
    required this.publishedAt,
    required this.contentHtml,
    required this.contentPreview,
    this.priority = 'normal',
    this.isPopup = false,
  });

  /// Higher number = more important. Used to sort the notice list.
  int get priorityRank {
    switch (priority) {
      case 'urgent':
        return 2;
      case 'high':
        return 1;
      default:
        return 0;
    }
  }

  factory Notice.fromJson(Map<String, dynamic> json) {
    return Notice(
      id: json['id'],
      title: json['title'],
      // 2. Parse the string from the API into a DateTime object
      publishedAt: DateTime.parse(json['published_at']),
      contentHtml: json['content_html'],
      contentPreview: json['content_preview'],
      priority: (json['priority'] ?? 'normal').toString(),
      isPopup: json['is_popup'] == true,
    );
  }
}