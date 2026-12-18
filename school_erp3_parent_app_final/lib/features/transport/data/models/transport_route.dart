// lib/features/transport/data/models/transport_route.dart
import 'route_stop.dart';

class TransportRoute {
  final int id;
  final String name;
  final double fare;
  final String? startTime;
  final String? endTime;
  final List<RouteStop> stops;

  TransportRoute({
    required this.id,
    required this.name,
    required this.fare,
    this.startTime,
    this.endTime,
    required this.stops,
  });

  factory TransportRoute.fromJson(Map<String, dynamic> json) {
    return TransportRoute(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String,
      fare: (json['fare'] as num?)?.toDouble() ?? 0.0,
      startTime: json['start_time'] as String?,
      endTime: json['end_time'] as String?,
      stops: (json['stops'] as List<dynamic>?)
          ?.map((stopJson) => RouteStop.fromJson(stopJson as Map<String, dynamic>))
          .toList() ?? [],
    );
  }
}