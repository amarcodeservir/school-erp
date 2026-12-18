// lib/features/digital_evaluation/presentation/osm_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../data/osm_repository.dart';
import '../data/models/osm_sheet.dart';

final osmRepositoryProvider = Provider<OsmRepository>((ref) => OsmRepository());

/// Active child id, or throws a friendly error if none selected.
final osmActiveStudentIdProvider = Provider.autoDispose<int>((ref) {
  final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
  if (selectedChild == null) throw 'No student selected.';
  return selectedChild['id'] as int;
});

final osmSheetsProvider =
    FutureProvider.autoDispose<List<OsmSheetListItem>>((ref) async {
  final repo = ref.watch(osmRepositoryProvider);
  return repo.getSheets(studentId: ref.watch(osmActiveStudentIdProvider));
});
