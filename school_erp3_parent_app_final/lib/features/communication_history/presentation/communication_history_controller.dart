import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/communication_history_repository.dart';

// FutureProvider.family to fetch communication history for a given channel and page.
// The parameter format is "channel:page" (e.g. "sms:1", "mail:2").
final communicationHistoryProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, arg) async {
  final parts = arg.split(':');
  final channel = parts[0];
  final page = int.parse(parts[1]);

  final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
  if (selectedChild == null) throw 'No student selected.';

  final repository = CommunicationHistoryRepository();
  return repository.getCommunicationHistory(
    studentId: selectedChild['id'],
    channel: channel,
    page: page,
  );
});
