// lib/features/transport/presentation/transport_controller.dart
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:school_erp_parent_app/features/dashboard/presentation/dashboard_controller.dart';
import '../data/models/student_transport_assignment.dart';
import '../data/models/vehicle_tracking.dart';
import '../data/transport_repository.dart';
import '../data/transport_state.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart'; // <<< ADDED: Geolocator import


final transportControllerProvider =
    AsyncNotifierProvider<TransportController, TransportState>(
  TransportController.new,
);

class TransportController extends AsyncNotifier<TransportState> {
  final _repository = TransportRepository();
  Timer? _locationUpdateTimer;
  StreamSubscription<Position>? _positionStreamSubscription; // <<< ADDED: For device location updates
  int? _studentId;

  bool _isValidLatLng(LatLng? point) {
    return point != null && (point.latitude != 0.0 && point.longitude != 0.0);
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
      _stopDeviceLocationTracking(); // <<< ADDED: Cleanup device location
    });

    // Start tracking device location immediately
    _startDeviceLocationTracking(); // <<< ADDED: Start device location tracking

    try {
      final response = await _repository.getStudentTransportStatus(studentId: _studentId!);

      if (response['is_assigned'] == false) {
        _stopTracking();
        return TransportState(isAssigned: false, errorMessage: response['message']);
      }

      final assignment = StudentTransportAssignment.fromJson(response);
      
      LatLng? calculatedInitialMapCenter;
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
        // deviceLocation will be updated by _startDeviceLocationTracking asynchronously
      );
      
      return newState;
    } catch (e, st) {
      _stopTracking();
      _stopDeviceLocationTracking(); // <<< ADDED: Cleanup device location on build error
      print('Error building TransportController: $e');
      return TransportState(isAssigned: false, errorMessage: 'Failed to load transport details: $e');
    }
  }

void _startTracking(int vehicleId) {
  _stopTracking();

  _locationUpdateTimer = Timer.periodic(const Duration(seconds: 10), (timer) async {
    try {
      final newLocation = await _repository.getVehicleLatestLocation(vehicleId: vehicleId);

      if (state.hasValue) {
        // Camera movement handled by screen widget on initial fit only

        state = AsyncData(state.value!.copyWith(
          vehicleLiveLocation: newLocation,
          currentVehicle: state.value!.currentVehicle?.copyWith(latestLocation: newLocation),
        ));
      }
    } catch (_) {
      if (state.hasValue) {
        state = AsyncData(state.value!.copyWith(errorMessage: 'Live tracking update failed.'));
      }
    }
  });
}

  // <<< ADDED: Device location tracking methods >>>
  Future<void> _startDeviceLocationTracking() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // Location services are not enabled don't continue
      // accessing the position and request users of the
      // App to enable the location services.
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return;
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      // Permissions are denied forever, handle appropriately.
      return;
    }

    _positionStreamSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // Update every 10 meters
      ),
    ).listen((Position position) {
      // Update state with new device location
      if (state.hasValue) {
        final newDeviceLocation = LatLng(position.latitude, position.longitude);
        if (_isValidLatLng(newDeviceLocation)) { // Ensure valid location before updating
          state = AsyncData(state.value!.copyWith(deviceLocation: newDeviceLocation));
        }
      }
    });
  }

  void _stopDeviceLocationTracking() {
    _positionStreamSubscription?.cancel();
    _positionStreamSubscription = null;
  }
  // <<< END ADDED: Device location tracking methods >>>

  void _stopTracking() {
    _locationUpdateTimer?.cancel();
    _locationUpdateTimer = null;
  }
}