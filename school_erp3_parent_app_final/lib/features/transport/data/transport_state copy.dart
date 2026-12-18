// lib/features/transport/data/transport_state.dart
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart'; // Import LatLng
import 'models/student_transport_assignment.dart';
import 'models/vehicle.dart';
import 'models/vehicle_tracking.dart';

class TransportState {
  final bool isAssigned;
  final StudentTransportAssignment? assignment;
  final Vehicle? currentVehicle;
  final VehicleTracking? vehicleLiveLocation;
  final String? errorMessage;
  final MapController mapController;
  final LatLng? initialMapCenter; // This MUST be present

  TransportState({
    required this.isAssigned,
    this.assignment,
    this.currentVehicle,
    this.vehicleLiveLocation,
    this.errorMessage,
    MapController? mapController,
    this.initialMapCenter, // This MUST be initialized
  }) : mapController = mapController ?? MapController();

  TransportState copyWith({
    bool? isAssigned,
    StudentTransportAssignment? assignment,
    Vehicle? currentVehicle,
    VehicleTracking? vehicleLiveLocation,
    String? errorMessage,
    LatLng? initialMapCenter, // Also add to copyWith
  }) {
    return TransportState(
      isAssigned: isAssigned ?? this.isAssigned,
      assignment: assignment ?? this.assignment,
      currentVehicle: currentVehicle ?? this.currentVehicle,
      vehicleLiveLocation: vehicleLiveLocation ?? this.vehicleLiveLocation,
      errorMessage: errorMessage,
      mapController: mapController ?? this.mapController, // Ensure mapController is passed or reused
      initialMapCenter: initialMapCenter ?? this.initialMapCenter, // Preserve or update
    );
  }
}