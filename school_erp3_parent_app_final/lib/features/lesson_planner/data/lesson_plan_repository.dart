// lib/features/lesson_planner/data/lesson_plan_repository.dart
import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';
import '../../../core/error/error_handler.dart';
import 'models/lesson_plan.dart';

/// Read-only access to the child's approved lesson plans. Funnelled through
/// [ErrorHandler] so callers receive typed `AppException`s only.
class LessonPlanRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<List<LessonPlanItem>> getLessonPlans({
    required int studentId,
    int? subjectId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/parent/lesson-plans',
        queryParameters: {
          'student_id': studentId,
          if (subjectId != null) 'subject_id': subjectId,
        },
      );
      return ResponseParser.dataMapList(response)
          .map(LessonPlanItem.fromJson)
          .toList();
    } catch (error, stackTrace) {
      throw ErrorHandler.handle(error, stackTrace);
    }
  }
}
