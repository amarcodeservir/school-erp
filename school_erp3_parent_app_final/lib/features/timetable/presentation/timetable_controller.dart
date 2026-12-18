import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/timetable_repository.dart';

// ==========================================================
// THE FIX: The state type must be a Map, not a List.
// ==========================================================
final timetableControllerProvider =
    AsyncNotifierProvider<TimetableController, Map<String, dynamic>>(
  TimetableController.new,
);

class TimetableController extends AsyncNotifier<Map<String, dynamic>> {
  final _repository = TimetableRepository();

  @override
  FutureOr<Map<String, dynamic>> build() {
    final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
    if (selectedChild == null) throw 'No student selected.';

    return _repository.getTimetable(studentId: selectedChild['id']);
  }
}