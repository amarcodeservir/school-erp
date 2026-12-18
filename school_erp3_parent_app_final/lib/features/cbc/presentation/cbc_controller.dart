import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../data/cbc_repository.dart';
import '../data/models/cbc_assessment_record.dart';

final cbcControllerProvider =
    AsyncNotifierProvider<CbcController, List<CbcAssessmentRecord>>(
  CbcController.new,
);

class CbcController extends AsyncNotifier<List<CbcAssessmentRecord>> {
  late CbcRepository _repository;

  @override
  Future<List<CbcAssessmentRecord>> build() async {
    _repository = ref.watch(cbcRepositoryProvider);
    return _fetchAssessments();
  }

  Future<List<CbcAssessmentRecord>> _fetchAssessments() async {
    final studentId =
        ref.watch(dashboardControllerProvider).value?.selectedChild?['id'];

    if (studentId == null) {
      return [];
    }

    return await _repository.getRecentAssessments(studentId: studentId as int);
  }
}
