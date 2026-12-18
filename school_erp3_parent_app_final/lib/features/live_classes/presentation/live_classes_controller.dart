import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../data/live_classes_repository.dart';
import '../data/models/live_class.dart';

class LiveClassesState {
  final List<LiveClass> upcomingClasses;
  final List<LiveClass> pastClasses;

  LiveClassesState({
    this.upcomingClasses = const [],
    this.pastClasses = const [],
  });
}

final liveClassesControllerProvider = AsyncNotifierProvider<LiveClassesController, LiveClassesState>(
  LiveClassesController.new,
);

class LiveClassesController extends AsyncNotifier<LiveClassesState> {
  @override
  FutureOr<LiveClassesState> build() async {
    final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
    if (selectedChild == null) {
      return LiveClassesState();
    }

    final studentId = selectedChild['id'];
    final repository = ref.watch(liveClassesRepositoryProvider);
    
    final result = await repository.getLiveClasses(studentId: studentId);

    return LiveClassesState(
      upcomingClasses: result['upcoming_classes'] ?? [],
      pastClasses: result['past_classes'] ?? [],
    );
  }
}
