// lib/features/transport/data/transport_repository.dart
import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';
import 'models/student_transport_assignment.dart';
import 'models/vehicle_tracking.dart';

class TransportRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<Map<String, dynamic>> getStudentTransportStatus({required int studentId}) async {
    final response = await _apiClient.dio.get(
      '/parent/transport',
      queryParameters: {'student_id': studentId},
    );
    // The API response includes 'is_assigned' directly
    return ResponseParser.asMap(response); // Return the whole response map
  }

  Future<VehicleTracking> getVehicleLatestLocation({required int vehicleId}) async {
    final response = await _apiClient.dio.get(
      '/parent/transport/location/$vehicleId',
    );
    return VehicleTracking.fromJson(ResponseParser.asMap(response));
  }
}
