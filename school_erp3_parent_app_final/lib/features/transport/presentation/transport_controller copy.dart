// lib/features/transport/presentation/transport_controller.dart
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart'; // <<< Correct import as per your working code
import 'package:latlong2/latlong.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/models/student_transport_assignment.dart';
import '../data/models/vehicle_tracking.dart';
import '../data/transport_repository.dart';
import '../data/transport_state.dart';
import 'package:flutter_map/flutter_map.dart'; // Needed for CameraFit, LatLngBounds


// Provider definition: Using AsyncNotifierProvider (NOT .autoDispose)
// This matches your HomeworkController and DashboardController
final transportControllerProvider =
    AsyncNotifierProvider<TransportController, TransportState>(
  TransportController.new,
);

// Class definition: Extending AsyncNotifier (NOT AutoDisposeAsyncNotifier)
// This matches your HomeworkController and DashboardController
class TransportController extends AsyncNotifier<TransportState> {
  final _repository = TransportRepository();
  Timer? _locationUpdateTimer;
  int? _studentId;

  // The `build` method signature as used in your working controllers
  @override
  FutureOr<TransportState> build() async {
    final selectedChild = ref.watch(dashboardControllerProvider).value?.selectedChild;
    if (selectedChild == null) {
      ref.invalidateSelf();
      return TransportState(isAssigned: false, errorMessage: 'No student selected.');
    }
    _studentId = selectedChild['id'];

    ref.onDispose(() {
      _stopTracking();
    });

    try {
      final response = await _repository.getStudentTransportStatus(studentId: _studentId!);

      if (response['is_assigned'] == false) {
        _stopTracking();
        return TransportState(isAssigned: false, errorMessage: response['message']);
      }

      final assignment = StudentTransportAssignment.fromJson(response);
      
      LatLng? calculatedInitialMapCenter;
      if (assignment.vehicle?.latestLocation != null) {
        calculatedInitialMapCenter = assignment.vehicle!.latestLocation!.latLng;
      } else if (assignment.assignmentStop != null) {
        calculatedInitialMapCenter = assignment.assignmentStop!.latLng;
      } else if (assignment.route != null && assignment.route!.stops.isNotEmpty) {
        calculatedInitialMapCenter = assignment.route!.stops.first.latLng;
      }
      
      final existingMapController = state.hasValue ? state.value!.mapController : null;

      // Start live tracking if enabled and vehicle exists
      if (assignment.vehicle?.trackingEnabled == true && assignment.vehicle?.id != null) {
        _startTracking(assignment.vehicle!.id);
      }

      final newState = TransportState(
        isAssigned: true,
        assignment: assignment,
        currentVehicle: assignment.vehicle,
        vehicleLiveLocation: assignment.vehicle?.latestLocation,
        initialMapCenter: calculatedInitialMapCenter,
        mapController: existingMapController,
      );

      // After building the state, if we have points, fit the camera.
      // This ensures all elements are in view on first load or refresh.
      final allPoints = <LatLng>[];
      if (newState.vehicleLiveLocation != null) allPoints.add(newState.vehicleLiveLocation!.latLng);
      for (var stop in newState.assignment?.route?.stops ?? []) {
        allPoints.add(stop.latLng);
      }
      if (newState.assignment?.assignmentStop != null) allPoints.add(newState.assignment!.assignmentStop!.latLng);

      // Check if mapController is ready before calling fitCamera
      // This usually means the widget tree has settled and the map is initialized.
      // We'll use a post-frame callback in the screen as it's more reliable for initial render.
      // Here, we just store the intention to fit, and the screen will execute it.
      if (allPoints.isNotEmpty) {
         // Optionally, store the calculated bounds in the state for the UI to use
         final bounds = LatLngBounds.fromPoints(allPoints);
         // You could add `LatLngBounds? mapBounds` to TransportState and update it here
         // For now, the screen will re-calculate, which is fine for this polling interval.
      }
      
      return newState; // Return the fully constructed state
    } catch (e, st) {
      _stopTracking();
      print('Error building TransportController: $e \n$st');
      return TransportState(isAssigned: false, errorMessage: 'Failed to load transport details: $e');
    }
  }

  void _startTracking(int vehicleId) {
    _stopTracking();

    _locationUpdateTimer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      try {
        final newLocation = await _repository.getVehicleLatestLocation(vehicleId: vehicleId);

        if (state.hasValue) {
          // Update the current position, and keep the current zoom.
          state.value!.mapController.move(newLocation.latLng, state.value!.mapController.camera.zoom);

          state = AsyncData(state.value!.copyWith(
            vehicleLiveLocation: newLocation,
            currentVehicle: state.value!.currentVehicle?.copyWith(latestLocation: newLocation),
          ));
        }
      } catch (e) {
        print('Error fetching live location: $e');
        if (state.hasValue) {
          state = AsyncData(state.value!.copyWith(errorMessage: 'Live tracking update failed: $e'));
        }
      }
    });
  }

  void _stopTracking() {
    _locationUpdateTimer?.cancel();
    _locationUpdateTimer = null;
  }
}