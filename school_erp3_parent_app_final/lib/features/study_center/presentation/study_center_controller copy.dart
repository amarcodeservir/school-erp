// lib/features/study_center/presentation/study_center_controller.dart
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/models/general_material_group.dart';
import '../data/models/syllabus_topic.dart';
import '../data/study_center_repository.dart';

// Combined state for Study Center
class StudyCenterState {
  final List<SyllabusTopic> syllabus;
  final List<GeneralMaterialGroup> generalMaterials;

  StudyCenterState({
    this.syllabus = const [],
    this.generalMaterials = const [],
  });

  StudyCenterState copyWith({
    List<SyllabusTopic>? syllabus,
    List<GeneralMaterialGroup>? generalMaterials,
  }) {
    return StudyCenterState(
      syllabus: syllabus ?? this.syllabus,
      generalMaterials: generalMaterials ?? this.generalMaterials,
    );
  }
}

final studyCenterControllerProvider =
    AsyncNotifierProvider<StudyCenterController, StudyCenterState>(
  StudyCenterController.new,
);

class StudyCenterController extends AsyncNotifier<StudyCenterState> {
  final _repository = StudyCenterRepository();
  int? _studentId;

  @override
  FutureOr<StudyCenterState> build() async {
    final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
    if (selectedChild == null) {
      ref.invalidateSelf();
      return StudyCenterState(generalMaterials: [], syllabus: []);
    }
    _studentId = selectedChild['id'];

    final syllabus = await _repository.getSyllabus(studentId: _studentId!);
    final generalMaterials = await _repository.getGeneralStudyMaterials(studentId: _studentId!);

    return StudyCenterState(
      syllabus: syllabus,
      generalMaterials: generalMaterials,
    );
  }

  Future<void> openMaterial(String content, String type) async {
    await _repository.openStudyMaterial(content, type);
  }
}