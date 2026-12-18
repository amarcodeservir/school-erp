// lib/features/transport/data/models/vehicle_tracking.dart
import 'package:latlong2/latlong.dart';

class VehicleTracking {
  final double latitude;
  final double longitude;
  final double? speed;
  final DateTime? recordedAt;

  VehicleTracking({
    required this.latitude,
    required this.longitude,
    this.speed,
    this.recordedAt,
  });

  LatLng get latLng => LatLng(latitude, longitude);

  factory VehicleTracking.fromJson(Map<String, dynamic> json) {
    return VehicleTracking(
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0, // Safely cast
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0, // Safely cast
      speed: (json['speed'] as num?)?.toDouble(), // Already safe
      recordedAt: json['recorded_at'] != null
          ? DateTime.parse(json['recorded_at'] as String)
          : null,
    );
  }
}