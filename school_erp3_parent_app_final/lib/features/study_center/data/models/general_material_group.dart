// lib/features/study_center/data/models/general_material_group.dart
import 'study_material.dart';

class GeneralMaterialGroup {
  final String subjectName;
  final List<StudyMaterial> materials;

  GeneralMaterialGroup({
    required this.subjectName,
    required this.materials,
  });

  factory GeneralMaterialGroup.fromJson(Map<String, dynamic> json) {
    return GeneralMaterialGroup(
      subjectName: json['subject_name'] as String,
      materials: (json['materials'] as List<dynamic>?)
              ?.map((m) => StudyMaterial.fromJson(m as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}