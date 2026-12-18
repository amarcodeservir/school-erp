import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import 'package:school_erp_parent_app/core/api/api_client.dart';
import 'package:school_erp_parent_app/core/error/error_handler.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/models/event.dart';

final eventControllerProvider = AsyncNotifierProvider<EventController, List<Event>>(EventController.new);

class EventController extends AsyncNotifier<List<Event>> {
  @override
  FutureOr<List<Event>> build() async {
    // Watch selected child to react to changes
    final dashboardState = ref.watch(dashboardControllerProvider);
    final selectedChildId = dashboardState.value?.selectedChild?['id'];

    if (selectedChildId == null) return [];

    return _fetchEvents(selectedChildId);
  }

  Future<List<Event>> _fetchEvents(int childId) async {
    try {
      final response = await ApiClient.instance.dio.get(
        '/parent/events',
        queryParameters: {'student_id': childId},
      );
      
      if (response.data is List) {
        return (response.data as List).map((e) => Event.fromJson(e)).toList();
      }
      return [];
    } catch (e, stackTrace) {
      throw ErrorHandler.handle(e, stackTrace);
    }
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
        final dashboardState = ref.read(dashboardControllerProvider);
        final selectedChildId = dashboardState.value?.selectedChild?['id'];
        if (selectedChildId == null) return [];
        return _fetchEvents(selectedChildId);
    });
  }
}
