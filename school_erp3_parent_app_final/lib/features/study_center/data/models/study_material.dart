// lib/features/study_center/data/models/study_material.dart
class StudyMaterial {
  final int id;
  final String title;
  final String type; // 'file', 'link', 'text'
  final String content; // URL for file/link, actual text for text
  final String subjectName;
  final DateTime createdAt;

  StudyMaterial({
    required this.id,
    required this.title,
    required this.type,
    required this.content,
    required this.subjectName,
    required this.createdAt,
  });

  factory StudyMaterial.fromJson(Map<String, dynamic> json) {
    return StudyMaterial(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] as String,
      type: json['type'] as String,
      content: json['content'] as String,
      subjectName: json['subject_name'] as String? ?? 'N/A',
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}