// lib/features/transport/presentation/transport_controller.dart
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/models/student_transport_assignment.dart';
import '../data/models/vehicle_tracking.dart';
import '../data/transport_repository.dart';
import '../data/transport_state.dart';
import 'package:flutter_map/flutter_map.dart'; // Needed for CameraFit, LatLngBounds


final transportControllerProvider =
    AsyncNotifierProvider<TransportController, TransportState>(
  TransportController.new,
);

class TransportController extends AsyncNotifier<TransportState> {
  final _repository = TransportRepository();
  Timer? _locationUpdateTimer;
  int? _studentId;

  // Helper to validate LatLng points, excluding LatLng(0,0) which is often a default for invalid data
  bool _isValidLatLng(LatLng? point) {
    return point != null && (point.latitude != 0.0 || point.longitude != 0.0);
  }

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
      // Prioritize valid live location, then assignment stop, then first route stop
      if (_isValidLatLng(assignment.vehicle?.latestLocation?.latLng)) {
        calculatedInitialMapCenter = assignment.vehicle!.latestLocation!.latLng;
      } else if (_isValidLatLng(assignment.assignmentStop?.latLng)) {
        calculatedInitialMapCenter = assignment.assignmentStop!.latLng;
      } else if (assignment.route != null && assignment.route!.stops.isNotEmpty) {
        final validStops = assignment.route!.stops.where((stop) => _isValidLatLng(stop.latLng)).toList();
        if (validStops.isNotEmpty) {
          calculatedInitialMapCenter = validStops.first.latLng;
        }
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
        initialMapCenter: calculatedInitialMapCenter, // Now guaranteed to be valid or null
        mapController: existingMapController,
      );
      
      return newState;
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
          // Only move map if the new location is valid (not 0,0)
          if (_isValidLatLng(newLocation.latLng)) {
            state.value!.mapController.move(newLocation.latLng, state.value!.mapController.camera.zoom);
          } else {
             print('Warning: Received invalid (0,0) live location for vehicle $vehicleId');
          }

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