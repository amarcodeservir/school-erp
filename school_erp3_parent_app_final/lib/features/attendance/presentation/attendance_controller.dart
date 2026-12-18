import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/attendance_repository.dart';

final attendanceControllerProvider =
    AsyncNotifierProvider<AttendanceController, Map<String, dynamic>>(
  AttendanceController.new,
);

class AttendanceController extends AsyncNotifier<Map<String, dynamic>> {
  final _repository = AttendanceRepository();

  @override
  FutureOr<Map<String, dynamic>> build() {
    final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
    if (selectedChild == null) {
      throw 'No student selected.';
    }
    
    final now = DateTime.now();
    return _repository.getAttendance(
      studentId: selectedChild['id'],
      month: now.month,
      year: now.year,
    );
  }

  Future<void> fetchAttendanceForMonth(DateTime date) async {
    final selectedChild = ref.read(dashboardControllerProvider).value?.selectedChild;
    if (selectedChild == null) return;

    state = const AsyncValue.loading();
    
    state = await AsyncValue.guard(() {
      return _repository.getAttendance(
        studentId: selectedChild['id'],
        month: date.month,
        year: date.year,
      );
    });
  }
}