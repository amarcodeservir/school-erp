// lib/features/classwork/presentation/classwork_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../data/classwork_repository.dart';

final classworkRepositoryProvider =
    Provider<ClassworkRepository>((ref) => ClassworkRepository());

/// Active child id, or throws a friendly error if none selected.
final classworkActiveStudentIdProvider = Provider.autoDispose<int>((ref) {
  final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
  if (selectedChild == null) throw 'No student selected.';
  return selectedChild['id'] as int;
});
