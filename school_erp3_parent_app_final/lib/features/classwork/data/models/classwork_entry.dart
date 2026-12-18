// lib/features/classwork/data/models/classwork_entry.dart

/// One classwork / logbook entry for the child's class.
class ClassworkEntry {
  final int id;
  final String type; // notes / classwork / homework …
  final String? date; // yyyy-MM-dd
  final String? topic;
  final String? content; // HTML
  final List<String> attachments; // absolute file URLs
  final int? subjectId;
  final String? subject;
  final String? teacher;

  ClassworkEntry({
    required this.id,
    required this.type,
    this.date,
    this.topic,
    this.content,
    required this.attachments,
    this.subjectId,
    this.subject,
    this.teacher,
  });

  factory ClassworkEntry.fromJson(Map<String, dynamic> json) {
    return ClassworkEntry(
      id: json['id'] as int,
      type: (json['type'] ?? 'classwork').toString(),
      date: json['date'] as String?,
      topic: json['topic'] as String?,
      content: json['content'] as String?,
      attachments: (json['attachments'] as List?)
              ?.map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList() ??
          const [],
      subjectId: json['subject_id'] is int
          ? json['subject_id'] as int
          : int.tryParse('${json['subject_id']}'),
      subject: json['subject'] as String?,
      teacher: json['teacher'] as String?,
    );
  }
}

/// A page of classwork entries plus the paginator cursor.
class ClassworkPage {
  final List<ClassworkEntry> entries;
  final int currentPage;
  final int lastPage;

  ClassworkPage({
    required this.entries,
    required this.currentPage,
    required this.lastPage,
  });

  bool get hasMore => currentPage < lastPage;
}
