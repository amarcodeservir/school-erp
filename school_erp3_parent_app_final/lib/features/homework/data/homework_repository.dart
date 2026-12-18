import 'package:dio/dio.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';
import '../../../core/error/error_handler.dart';
import 'models/homework.dart';

class HomeworkRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<List<Homework>> getHomework({required int studentId}) async {
    try {
      final response = await _apiClient.dio.get(
        '/parent/homework',
        queryParameters: {'student_id': studentId},
      );
      return ResponseParser.dataList(response)
          .map((e) => Homework.fromJson(e))
          .toList();
    } catch (e, stackTrace) {
      throw ErrorHandler.handle(e, stackTrace);
    }
  }

  Future<void> submitHomework({
    required int studentId,
    required int homeworkId,
    required String filePath,
  }) async {
    try {
      final formData = FormData.fromMap({
        'student_id': studentId,
        'submission_file': await MultipartFile.fromFile(filePath),
      });

      await _apiClient.dio.post(
        '/parent/homework/$homeworkId/submit',
        data: formData,
      );
    } catch (e, stackTrace) {
      throw ErrorHandler.handle(e, stackTrace);
    }
  }
}