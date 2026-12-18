import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/school_visit_repository.dart';

final schoolVisitsRepositoryProvider = Provider<SchoolVisitRepository>((ref) {
  return SchoolVisitRepository();
});

final schoolVisitsProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
  if (selectedChild == null) throw 'No student selected.';

  final repository = ref.watch(schoolVisitsRepositoryProvider);
  return repository.getVisits(studentId: selectedChild['id']);
});
