// lib/features/dashboard/presentation/dashboard_controller.dart
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../data/dashboard_repository.dart';
import '../data/dashboard_state.dart';

final dashboardControllerProvider =
    AsyncNotifierProvider<DashboardController, DashboardState>(
  DashboardController.new,
);

class DashboardController extends AsyncNotifier<DashboardState> {
  final _repository = DashboardRepository();
  final _storageService = SecureStorageService();

  @override
  FutureOr<DashboardState> build() async {
    // HARDENING: Wait for authentication state to be READY
    final user = await ref.watch(authControllerProvider.future);
    
    if (user == null) {
      // Return empty state instead of failing, UI will handle transition
      return DashboardState();
    }

    try {
      final children = await _repository.getChildren();
      if (children.isEmpty) {
        return DashboardState();
      }
      final firstChild = children.first;
      final dashboardData = await _repository.getDashboardData(firstChild['id']);
      return DashboardState(
        children: children,
        selectedChild: firstChild,
        dashboardData: dashboardData,
      );
    } catch (e) {
      rethrow;
    }
  }

  Future<void> selectChild(dynamic child) async {
    final currentState = state.value;
    if (currentState == null) return;
    state = AsyncData(currentState.copyWith(isLoadingDetails: true, selectedChild: child));
    final dashboardData = await _repository.getDashboardData(child['id']);
    state = AsyncData(currentState.copyWith(
      selectedChild: child,
      dashboardData: dashboardData,
      isLoadingDetails: false,
    ));
  }
  
  Future<void> logout() async {
    // Delegate core logout logic to AuthController
    await ref.read(authControllerProvider.notifier).logout();
    // Cache invalidation happens automatically via authControllerProvider.future watch in build()
  }
}