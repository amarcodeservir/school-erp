import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';
import '../../../core/error/error_handler.dart';
import 'models/assessment_result_record.dart';

/// Read-only access to the active child's published continuous-assessment
/// results. One endpoint; visibility is enforced server-side (published only).
class AssessmentRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<List<AssessmentResultRecord>> getResults({required int studentId}) async {
    try {
      final response = await _apiClient.dio.get(
        '/parent/assessments',
        queryParameters: {'student_id': studentId},
      );

      return ResponseParser.dataList(response)
          .map((e) => AssessmentResultRecord.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e, stackTrace) {
      throw ErrorHandler.handle(e, stackTrace);
    }
  }
}

final assessmentRepositoryProvider = Provider<AssessmentRepository>((ref) {
  return AssessmentRepository();
});
