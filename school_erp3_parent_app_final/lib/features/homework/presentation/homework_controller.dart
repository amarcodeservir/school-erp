// lib/features/homework/presentation/homework_controller.dart
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/models/homework.dart'; // <<< Import the new model
import '../data/homework_repository.dart';

// The provider now manages a List of Homework models
final homeworkControllerProvider =
    AsyncNotifierProvider<HomeworkController, List<Homework>>(
  HomeworkController.new,
);

class HomeworkController extends AsyncNotifier<List<Homework>> {
  final _repository = HomeworkRepository();
  late int _studentId;

  @override
  FutureOr<List<Homework>> build() {
    final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
    if (selectedChild == null) {
      throw 'No student selected.';
    }
    _studentId = selectedChild['id'];
    return _repository.getHomework(studentId: _studentId);
  }

  Future<void> submitHomework({
    required int homeworkId,
    required String filePath,
  }) async {
    await _repository.submitHomework(
      studentId: _studentId,
      homeworkId: homeworkId,
      filePath: filePath,
    );
    // Invalidate the provider to re-fetch the homework list and show the updated status
    ref.invalidateSelf();
  }
}