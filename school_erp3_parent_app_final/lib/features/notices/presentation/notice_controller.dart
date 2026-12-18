// lib/features/notices/presentation/notice_controller.dart
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/models/notice.dart'; // <<< Import the new model
import '../data/notice_repository.dart';

// The provider now manages a List of Notice models
final noticeControllerProvider =
    AsyncNotifierProvider<NoticeController, List<Notice>>(
  NoticeController.new,
);

class NoticeController extends AsyncNotifier<List<Notice>> {
  final _repository = NoticeRepository();

  @override
  FutureOr<List<Notice>> build() {
    final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
    if (selectedChild == null) throw 'No student selected.';

    return _repository.getNotices(studentId: selectedChild['id']);
  }
}