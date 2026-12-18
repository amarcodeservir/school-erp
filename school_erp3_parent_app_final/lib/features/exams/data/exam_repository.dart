import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';
import '../../../core/error/error_handler.dart';

class ExamRepository {
  final ApiClient _apiClient = ApiClient.instance;

  /// Download the SERVER-rendered admit-card PDF as bytes (auth token attached
  /// by the Dio interceptor). The document is laid out on the backend, so the
  /// app just previews it — no on-device rebuild.
  Future<Uint8List> downloadAdmitCardPdf({
    required int studentId,
    required int examId,
  }) async {
    try {
      final response = await _apiClient.dio.get<List<int>>(
        '/parent/exams/admit-card/$examId/pdf',
        queryParameters: {'student_id': studentId},
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data ?? const []);
    } catch (error, stackTrace) {
      throw ErrorHandler.handle(error, stackTrace);
    }
  }

  /// Download the SERVER-rendered report-card PDF as bytes.
  Future<Uint8List> downloadReportCardPdf({
    required int studentId,
    required int setupId,
  }) async {
    try {
      final response = await _apiClient.dio.get<List<int>>(
        '/parent/exams/report-card/$setupId/pdf',
        queryParameters: {'student_id': studentId},
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data ?? const []);
    } catch (error, stackTrace) {
      throw ErrorHandler.handle(error, stackTrace);
    }
  }

  // This method now fetches the new "Exam Hub" data
  Future<List<dynamic>> getExamList({required int studentId}) async {
    final response = await _apiClient.dio.get(
      '/parent/exams',
      queryParameters: {'student_id': studentId},
    );
    return ResponseParser.dataList(response);
  }

  // NEW METHOD to fetch admit card data
  Future<Map<String, dynamic>> getAdmitCardData({required int studentId, required int examId}) async {
    final response = await _apiClient.dio.get(
      '/parent/exams/admit-card/$examId',
      queryParameters: {'student_id': studentId},
    );
    return ResponseParser.dataMap(response);
  }

  Future<String> getReportCardHtml({required int studentId, required int setupId}) async {
    final response = await _apiClient.dio.get(
      '/parent/exams/report-card/$setupId',
      queryParameters: {'student_id': studentId},
    );
    final html = ResponseParser.asMap(response)['html_content'];
    return html is String ? html : '';
  }

  Future<Map<String, dynamic>> getUploadedMarksheetUrl({required int marksheetId}) async {
    final response = await _apiClient.dio.get(
      '/parent/exams/uploaded-marksheet/$marksheetId',
    );
    return ResponseParser.asMap(response);
  }
}
