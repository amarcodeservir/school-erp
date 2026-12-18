import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/library_repository.dart';

class LibraryState {
  final String searchQuery;
  final int? categoryId;
  final AsyncValue<Map<String, dynamic>> data;

  LibraryState({
    this.searchQuery = '',
    this.categoryId,
    this.data = const AsyncValue.loading(),
  });

  LibraryState copyWith({
    String? searchQuery,
    int? Function()? categoryId,
    AsyncValue<Map<String, dynamic>>? data,
  }) {
    return LibraryState(
      searchQuery: searchQuery ?? this.searchQuery,
      categoryId: categoryId != null ? categoryId() : this.categoryId,
      data: data ?? this.data,
    );
  }
}

final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  return LibraryRepository();
});

final libraryControllerProvider =
    AsyncNotifierProvider.autoDispose<LibraryController, LibraryState>(
  LibraryController.new,
);

class LibraryController extends AsyncNotifier<LibraryState> {
  final _repository = LibraryRepository();

  @override
  FutureOr<LibraryState> build() async {
    final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
    if (selectedChild == null) {
      return LibraryState(data: const AsyncValue.error('No student selected.', StackTrace.empty));
    }

    try {
      final res = await _repository.getLibraryData(
        studentId: selectedChild['id'],
        search: '',
        categoryId: null,
      );
      return LibraryState(data: AsyncValue.data(res));
    } catch (e, stack) {
      return LibraryState(data: AsyncValue.error(e, stack));
    }
  }

  Future<void> updateSearch(String query) async {
    final selectedChild = ref.read(dashboardControllerProvider).value?.selectedChild;
    if (selectedChild == null) return;

    final currentState = state.value ?? LibraryState();
    state = AsyncValue.data(currentState.copyWith(
      searchQuery: query,
      data: const AsyncValue.loading(),
    ));

    state = await AsyncValue.guard(() async {
      final updatedState = state.value!;
      final res = await _repository.getLibraryData(
        studentId: selectedChild['id'],
        search: updatedState.searchQuery,
        categoryId: updatedState.categoryId,
      );
      return updatedState.copyWith(data: AsyncValue.data(res));
    });
  }

  Future<void> updateCategory(int? categoryId) async {
    final selectedChild = ref.read(dashboardControllerProvider).value?.selectedChild;
    if (selectedChild == null) return;

    final currentState = state.value ?? LibraryState();
    state = AsyncValue.data(currentState.copyWith(
      categoryId: () => categoryId,
      data: const AsyncValue.loading(),
    ));

    state = await AsyncValue.guard(() async {
      final updatedState = state.value!;
      final res = await _repository.getLibraryData(
        studentId: selectedChild['id'],
        search: updatedState.searchQuery,
        categoryId: updatedState.categoryId,
      );
      return updatedState.copyWith(data: AsyncValue.data(res));
    });
  }

  Future<void> refresh() async {
    final selectedChild = ref.read(dashboardControllerProvider).value?.selectedChild;
    if (selectedChild == null) return;

    final currentState = state.value ?? LibraryState();
    state = AsyncValue.data(currentState.copyWith(data: const AsyncValue.loading()));

    state = await AsyncValue.guard(() async {
      final updatedState = state.value!;
      final res = await _repository.getLibraryData(
        studentId: selectedChild['id'],
        search: updatedState.searchQuery,
        categoryId: updatedState.categoryId,
      );
      return updatedState.copyWith(data: AsyncValue.data(res));
    });
  }
}
