// lib/features/transport/data/models/student_transport_assignment.dart
import 'vehicle.dart';
import 'transport_route.dart';
import 'route_stop.dart';

class StudentTransportAssignment {
  final int studentId;
  final Vehicle? vehicle;
  final TransportRoute? route;
  final RouteStop? assignmentStop;

  StudentTransportAssignment({
    required this.studentId,
    this.vehicle,
    this.route,
    this.assignmentStop,
  });

  factory StudentTransportAssignment.fromJson(Map<String, dynamic> json) {
    return StudentTransportAssignment(
      studentId: (json['student_id'] as num?)?.toInt() ?? 0, // Safely cast
      vehicle: json['vehicle'] != null
          ? Vehicle.fromJson(json['vehicle'] as Map<String, dynamic>)
          : null,
      route: json['route'] != null
          ? TransportRoute.fromJson(json['route'] as Map<String, dynamic>)
          : null,
      assignmentStop: json['assignment_stop'] != null
          ? RouteStop.fromJson(json['assignment_stop'] as Map<String, dynamic>)
          : null,
    );
  }
}