// lib/features/ptm/presentation/ptm_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../data/ptm_repository.dart';
import '../data/models/ptm_models.dart';

final ptmRepositoryProvider = Provider<PtmRepository>((ref) {
  return PtmRepository();
});

/// The currently selected child's id, or throws a friendly error if none.
/// Exposed as a provider so action flows (e.g. submitting feedback) can read it
/// without re-implementing the lookup.
final ptmActiveStudentIdProvider = Provider.autoDispose<int>((ref) {
  final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
  if (selectedChild == null) throw 'No student selected.';
  return selectedChild['id'] as int;
});

int _activeStudentId(Ref ref) => ref.watch(ptmActiveStudentIdProvider);

/// PTM invitation list for the active child.
final ptmMeetingsProvider =
    FutureProvider.autoDispose<List<PtmMeetingListItem>>((ref) async {
  final repo = ref.watch(ptmRepositoryProvider);
  return repo.getMeetings(studentId: _activeStudentId(ref));
});

/// PTM detail (remarks + feedback) for a single meeting.
final ptmMeetingDetailProvider = FutureProvider.autoDispose
    .family<PtmMeetingDetail, int>((ref, meetingId) async {
  final repo = ref.watch(ptmRepositoryProvider);
  return repo.getMeetingDetail(
    studentId: _activeStudentId(ref),
    meetingId: meetingId,
  );
});
