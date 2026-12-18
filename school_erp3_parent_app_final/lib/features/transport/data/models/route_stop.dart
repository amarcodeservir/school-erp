// lib/features/transport/data/models/route_stop.dart
import 'package:latlong2/latlong.dart';

class RouteStop {
  final int id;
  final String name;
  final double latitude;
  final double longitude;
  final int stopOrder;
  final String? pickupTime;
  final String? dropTime;

  RouteStop({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.stopOrder,
    this.pickupTime,
    this.dropTime,
  });

  LatLng get latLng => LatLng(latitude, longitude);

  factory RouteStop.fromJson(Map<String, dynamic> json) {
    final lat = (json['latitude'] as num?)?.toDouble();
    final lon = (json['longitude'] as num?)?.toDouble();

    if (lat == null || lon == null) {
      throw FormatException("Invalid coordinate data for RouteStop: ${json['name']}");
    }

    return RouteStop(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String,
      latitude: lat,
      longitude: lon,
      stopOrder: (json['stop_order'] as num?)?.toInt() ?? 0,
      pickupTime: json['pickup_time'] as String?,
      dropTime: json['drop_time'] as String?,
    );
  }
}