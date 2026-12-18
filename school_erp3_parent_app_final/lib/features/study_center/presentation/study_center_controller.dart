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
  final String searchQuery;

  StudyCenterState({
    this.syllabus = const [],
    this.generalMaterials = const [],
    this.searchQuery = '',
  });

  StudyCenterState copyWith({
    List<SyllabusTopic>? syllabus,
    List<GeneralMaterialGroup>? generalMaterials,
    String? searchQuery,
  }) {
    return StudyCenterState(
      syllabus: syllabus ?? this.syllabus,
      generalMaterials: generalMaterials ?? this.generalMaterials,
      searchQuery: searchQuery ?? this.searchQuery,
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

  // Track the current search query
  String _currentSearchQuery = '';

  @override
  FutureOr<StudyCenterState> build() async {
    final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
    if (selectedChild == null) {
      ref.invalidateSelf();
      return StudyCenterState(generalMaterials: [], syllabus: []);
    }
    _studentId = selectedChild['id'];

    // Fetch with initial search query (which is empty on first build)
    final syllabus = await _repository.getSyllabus(studentId: _studentId!, searchQuery: _currentSearchQuery);
    final generalMaterials = await _repository.getGeneralStudyMaterials(studentId: _studentId!, searchQuery: _currentSearchQuery);

    return StudyCenterState(
      syllabus: syllabus,
      generalMaterials: generalMaterials,
      searchQuery: _currentSearchQuery,
    );
  }

  // Method to update search query and re-fetch data
  Future<void> updateSearchQuery(String query) async {
    // If there's no student, don't try to search
    if (_studentId == null) return;
    
    _currentSearchQuery = query;

    // Set state to loading while new data is fetched
    // We create a new AsyncLoading object, without keeping previous state in the UI.
    // This is simpler and often better to indicate a full refresh.
    state = const AsyncValue.loading(); 

    try {
      final syllabus = await _repository.getSyllabus(studentId: _studentId!, searchQuery: _currentSearchQuery);
      final generalMaterials = await _repository.getGeneralStudyMaterials(studentId: _studentId!, searchQuery: _currentSearchQuery);

      state = AsyncData(StudyCenterState(
        syllabus: syllabus,
        generalMaterials: generalMaterials,
        searchQuery: _currentSearchQuery,
      ));
    } catch (e, st) {
      // Create a new AsyncError, as shown in your DashboardController
      state = AsyncValue.error(e, st);
    }
  }

  // Reverted: Open material directly using url_launcher
  Future<void> openMaterial(String content) async {
    await _repository.openStudyMaterial(content);
  }
}