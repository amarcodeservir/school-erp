// lib/features/transport/data/models/vehicle.dart
import 'vehicle_tracking.dart';

class Vehicle {
  final int id;
  final String vehicleNumber;
  final String? model;
  final String? driverName;
  final String? driverPhone;
  final bool trackingEnabled;
  VehicleTracking? latestLocation;

  Vehicle({
    required this.id,
    required this.vehicleNumber,
    this.model,
    this.driverName,
    this.driverPhone,
    this.trackingEnabled = false,
    this.latestLocation,
  });

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    return Vehicle(
      id: (json['id'] as num?)?.toInt() ?? 0, // Safely cast
      vehicleNumber: json['vehicle_number'] as String,
      model: json['model'] as String?,
      driverName: json['driver_name'] as String?,
      driverPhone: json['driver_phone'] as String?,
      trackingEnabled: json['tracking_enabled'] as bool? ?? false, // Safely cast boolean
      latestLocation: json['latest_location'] != null
          ? VehicleTracking.fromJson(json['latest_location'] as Map<String, dynamic>)
          : null,
    );
  }
  
  Vehicle copyWith({
    VehicleTracking? latestLocation,
  }) {
    return Vehicle(
      id: id,
      vehicleNumber: vehicleNumber,
      model: model,
      driverName: driverName,
      driverPhone: driverPhone,
      trackingEnabled: trackingEnabled,
      latestLocation: latestLocation ?? this.latestLocation,
    );
  }
}