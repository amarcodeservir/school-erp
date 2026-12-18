import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/fee_repository.dart';
import '../data/models/fee_models.dart';

final feeControllerProvider = AsyncNotifierProvider<FeeController, FeeData>(
  FeeController.new,
);

class FeeController extends AsyncNotifier<FeeData> {
  final _repository = FeeRepository();

  @override
  FutureOr<FeeData> build() {
    final selectedChild =
        ref.watch(dashboardControllerProvider).value?.selectedChild;
    if (selectedChild == null) throw 'No student selected.';

    return _repository.getFeeData(studentId: selectedChild['id']);
  }

  // ✅ Creates order and returns gateway details (UPI ID, QR URL, etc.)
  Future<Map<String, dynamic>> createOrder({
    required int studentFeeId,
    required double amount,
    String? phoneNumber,
  }) async {
    return await _repository.createOrder(
      studentFeeId: studentFeeId,
      amount: amount,
      phoneNumber: phoneNumber,
    );
  }

  // ✅ Proxies the M-Pesa status check
  Future<Map<String, dynamic>> checkMpesaStatus(String orderId) async {
    return await _repository.checkMpesaStatus(orderId: orderId);
  }

  // ✅ Uploads proof and refreshes list
  Future<void> uploadProof({
    required String orderId,
    required String utr,
    required String filePath,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await _repository.uploadProof(
        orderId: orderId,
        utr: utr,
        filePath: filePath,
      );
      
      // Refresh data to show updated status
      final selectedChild =
          ref.read(dashboardControllerProvider).value?.selectedChild;
      return _repository.getFeeData(studentId: selectedChild!['id']);
    });
  }
}