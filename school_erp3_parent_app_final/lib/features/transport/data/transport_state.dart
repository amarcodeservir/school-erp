// lib/features/transport/data/transport_state.dart
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'models/student_transport_assignment.dart';
import 'models/vehicle.dart';
import 'models/vehicle_tracking.dart';

class TransportState {
  final bool isAssigned;
  final StudentTransportAssignment? assignment;
  final Vehicle? currentVehicle;
  final VehicleTracking? vehicleLiveLocation;
  final LatLng? deviceLocation; // <<< ADDED: Device's current location
  final String? errorMessage;
  final MapController mapController;
  final LatLng? initialMapCenter;

  TransportState({
    required this.isAssigned,
    this.assignment,
    this.currentVehicle,
    this.vehicleLiveLocation,
    this.deviceLocation, // <<< ADDED
    this.errorMessage,
    MapController? mapController,
    this.initialMapCenter,
  }) : mapController = mapController ?? MapController();

  TransportState copyWith({
    bool? isAssigned,
    StudentTransportAssignment? assignment,
    Vehicle? currentVehicle,
    VehicleTracking? vehicleLiveLocation,
    LatLng? deviceLocation, // <<< ADDED
    String? errorMessage,
    LatLng? initialMapCenter,
  }) {
    return TransportState(
      isAssigned: isAssigned ?? this.isAssigned,
      assignment: assignment ?? this.assignment,
      currentVehicle: currentVehicle ?? this.currentVehicle,
      vehicleLiveLocation: vehicleLiveLocation ?? this.vehicleLiveLocation,
      deviceLocation: deviceLocation ?? this.deviceLocation, // <<< ADDED
      errorMessage: errorMessage,
      mapController: mapController ?? this.mapController,
      initialMapCenter: initialMapCenter ?? this.initialMapCenter,
    );
  }
}