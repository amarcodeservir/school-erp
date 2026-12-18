import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';
import '../../../core/error/error_handler.dart';

class LibraryRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<Map<String, dynamic>> getLibraryData({
    required int studentId,
    String? search,
    int? categoryId,
  }) async {
    final Map<String, dynamic> queryParameters = {
      'student_id': studentId,
    };
    if (search != null && search.isNotEmpty) {
      queryParameters['search'] = search;
    }
    if (categoryId != null) {
      queryParameters['category'] = categoryId;
    }

    try {
      final response = await _apiClient.dio.get(
        '/parent/library',
        queryParameters: queryParameters,
      );
      return ResponseParser.asMap(response);
    } catch (e, stackTrace) {
      throw ErrorHandler.handle(e, stackTrace);
    }
  }

  Future<Map<String, dynamic>> requestBook({
    required int studentId,
    required int bookId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/parent/library/request',
        data: {
          'student_id': studentId,
          'book_id': bookId,
        },
      );
      return ResponseParser.asMap(response);
    } catch (e, stackTrace) {
      throw ErrorHandler.handle(e, stackTrace);
    }
  }
}
