import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:school_erp_parent_app/features/study_center/data/models/syllabus_topic.dart';
import 'package:school_erp_parent_app/features/study_center/data/study_center_repository.dart';

class SyllabusState {
  final Map<String, List<SyllabusTopic>> groupedTopics;
  final String? selectedSubject;

  SyllabusState({
    this.groupedTopics = const {},
    this.selectedSubject,
  });

  SyllabusState copyWith({
    Map<String, List<SyllabusTopic>>? groupedTopics,
    String? selectedSubject,
  }) {
    return SyllabusState(
      groupedTopics: groupedTopics ?? this.groupedTopics,
      selectedSubject: selectedSubject ?? this.selectedSubject,
    );
  }
}

final syllabusControllerProvider = AsyncNotifierProvider<SyllabusController, SyllabusState>(
  SyllabusController.new,
);

class SyllabusController extends AsyncNotifier<SyllabusState> {
  final _repository = StudyCenterRepository();

  @override
  FutureOr<SyllabusState> build() async {
    final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
    if (selectedChild == null) {
      ref.invalidateSelf();
      return SyllabusState();
    }
    
    final studentId = selectedChild['id'];
    final topics = await _repository.getSyllabus(studentId: studentId);

    final Map<String, List<SyllabusTopic>> grouped = {};
    for (var topic in topics) {
      final subject = (topic.subjectName.isNotEmpty) ? topic.subjectName : 'General';
      if (!grouped.containsKey(subject)) {
        grouped[subject] = [];
      }
      grouped[subject]!.add(topic);
    }

    String? defaultSubject;
    if (grouped.isNotEmpty) {
      defaultSubject = grouped.keys.first;
    }

    return SyllabusState(
      groupedTopics: grouped,
      selectedSubject: defaultSubject,
    );
  }

  void selectSubject(String subject) {
    if (state.value != null) {
      state = AsyncData(state.value!.copyWith(selectedSubject: subject));
    }
  }
}
