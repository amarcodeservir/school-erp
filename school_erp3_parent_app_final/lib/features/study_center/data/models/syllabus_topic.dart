// lib/features/study_center/data/models/syllabus_topic.dart
import 'study_material.dart';

class SyllabusTopic {
  final int id;
  final String title;
  final String? description;
  final String subjectName;
  final List<StudyMaterial> materials;
  final List<SyllabusTopic> children;

  SyllabusTopic({
    required this.id,
    required this.title,
    this.description,
    required this.subjectName,
    required this.materials,
    required this.children,
  });

  factory SyllabusTopic.fromJson(Map<String, dynamic> json) {
    return SyllabusTopic(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] as String,
      description: json['description'] as String?,
      subjectName: json['subject_name'] as String? ?? 'N/A',
      materials: (json['materials'] as List<dynamic>?)
              ?.map((m) => StudyMaterial.fromJson(m as Map<String, dynamic>))
              .toList() ??
          [],
      children: (json['children'] as List<dynamic>?)
              ?.map((c) => SyllabusTopic.fromJson(c as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}