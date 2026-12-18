import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/health_repository.dart';

final healthRecordsProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
  if (selectedChild == null) throw 'No student selected.';

  final repository = HealthRepository();
  return repository.getHealthRecords(studentId: selectedChild['id']);
});
