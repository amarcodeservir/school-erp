import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../data/assessment_repository.dart';
import '../data/models/assessment_result_record.dart';

/// Loads the active child's published assessment results. Subject filtering is
/// done client-side off this list (the result set is small), so switching the
/// active child re-fetches but switching the subject chip does not.
final assessmentControllerProvider =
    AsyncNotifierProvider<AssessmentController, List<AssessmentResultRecord>>(
  AssessmentController.new,
);

class AssessmentController extends AsyncNotifier<List<AssessmentResultRecord>> {
  late AssessmentRepository _repository;

  @override
  Future<List<AssessmentResultRecord>> build() async {
    _repository = ref.watch(assessmentRepositoryProvider);

    final studentId =
        ref.watch(dashboardControllerProvider).value?.selectedChild?['id'];
    if (studentId == null) {
      return [];
    }

    return _repository.getResults(studentId: studentId as int);
  }
}
