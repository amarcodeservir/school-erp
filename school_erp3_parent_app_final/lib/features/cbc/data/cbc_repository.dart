import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';
import '../../../core/error/error_handler.dart';
import 'models/cbc_assessment_record.dart';

class CbcRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<List<CbcAssessmentRecord>> getRecentAssessments({required int studentId}) async {
    try {
      final response = await _apiClient.dio.get(
        '/parent/cbc/assessments',
        queryParameters: {
          'student_id': studentId,
        },
      );

      return ResponseParser.dataList(response)
          .map((e) => CbcAssessmentRecord.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e, stackTrace) {
      throw ErrorHandler.handle(e, stackTrace);
    }
  }

  /// Download the SERVER-rendered CBC report card PDF as bytes
  Future<Uint8List> downloadReportCardPdf({required int studentId}) async {
    try {
      final response = await _apiClient.dio.get<List<int>>(
        '/parent/cbc/report-card/pdf',
        queryParameters: {'student_id': studentId},
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data ?? const []);
    } catch (e, stackTrace) {
      throw ErrorHandler.handle(e, stackTrace);
    }
  }
}

final cbcRepositoryProvider = Provider<CbcRepository>((ref) {
  return CbcRepository();
});
