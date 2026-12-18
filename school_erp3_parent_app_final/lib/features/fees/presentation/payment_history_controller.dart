import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/fee_repository.dart';
import '../data/models/payment_history_item.dart';

final paymentHistoryControllerProvider =
    AsyncNotifierProvider<PaymentHistoryController, List<PaymentHistoryItem>>(
  PaymentHistoryController.new,
);

class PaymentHistoryController extends AsyncNotifier<List<PaymentHistoryItem>> {
  final _repository = FeeRepository();

  @override
  FutureOr<List<PaymentHistoryItem>> build() {
    final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
    if (selectedChild == null) throw 'No student selected.';

    return _fetchHistory(selectedChild['id']);
  }

  Future<List<PaymentHistoryItem>> _fetchHistory(int studentId) async {
    final historyJson = await _repository.getPaymentHistory(studentId: studentId);
    return historyJson.map((json) => PaymentHistoryItem.fromJson(json)).toList();
  }
}