class Event {
  final String id;
  final String title;
  final String? description;
  final DateTime startDate;
  final DateTime endDate;
  final String type; // holiday, exam, homework, event
  final String category;

  Event({
    required this.id,
    required this.title,
    this.description,
    required this.startDate,
    required this.endDate,
    required this.type,
    required this.category,
  });

  factory Event.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic date) {
      if (date == null || date.toString().isEmpty) return DateTime.now();
      try {
        return DateTime.parse(date.toString());
      } catch (_) {
        return DateTime.now();
      }
    }

    return Event(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'No Title',
      description: json['description']?.toString(),
      startDate: parseDate(json['start_date']),
      endDate: parseDate(json['end_date']),
      type: json['type']?.toString() ?? 'event',
      category: json['category']?.toString() ?? 'General',
    );
  }
}
