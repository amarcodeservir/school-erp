// lib/features/lesson_planner/presentation/lesson_plan_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../data/lesson_plan_repository.dart';
import '../data/models/lesson_plan.dart';

final lessonPlanRepositoryProvider =
    Provider<LessonPlanRepository>((ref) => LessonPlanRepository());

final lessonPlansProvider =
    FutureProvider.autoDispose<List<LessonPlanItem>>((ref) async {
  final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
  if (selectedChild == null) throw 'No student selected.';

  final repo = ref.watch(lessonPlanRepositoryProvider);
  return repo.getLessonPlans(studentId: selectedChild['id'] as int);
});
