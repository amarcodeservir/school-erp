import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';

class GalleryRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<Map<String, dynamic>> getAlbums({
    required int studentId,
  }) async {
    final response = await _apiClient.dio.get(
      '/parent/gallery',
      queryParameters: {
        'student_id': studentId,
      },
    );
    return ResponseParser.asMap(response);
  }

  Future<Map<String, dynamic>> getAlbumDetails({
    required int studentId,
    required int albumId,
  }) async {
    final response = await _apiClient.dio.get(
      '/parent/gallery/$albumId',
      queryParameters: {
        'student_id': studentId,
      },
    );
    return ResponseParser.asMap(response);
  }
}
