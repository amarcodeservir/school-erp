// lib/features/classwork/data/classwork_repository.dart
import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';
import '../../../core/error/error_handler.dart';
import 'models/classwork_entry.dart';

/// Read access to the Study Center → Classwork & Logbook feed. The endpoint
/// returns a Laravel paginator under `data`, so we unwrap `data.data` for the
/// rows and read the page cursor from the same envelope. Funnelled through
/// [ErrorHandler] for typed errors.
class ClassworkRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<ClassworkPage> getClasswork({
    required int studentId,
    String? date, // yyyy-MM-dd
    int? subjectId,
    int page = 1,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '/parent/study-center/classwork',
        queryParameters: {
          'student_id': studentId,
          'page': page,
          if (date != null && date.isNotEmpty) 'date': date,
          if (subjectId != null) 'subject_id': subjectId,
        },
      );

      final body = ResponseParser.asMap(response);
      final paginator = body['data'];
      if (paginator is! Map) {
        return ClassworkPage(entries: const [], currentPage: 1, lastPage: 1);
      }

      final rows = (paginator['data'] as List?) ?? const [];
      final entries = rows
          .map((e) => ClassworkEntry.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();

      int toInt(dynamic v, int fallback) =>
          v is int ? v : int.tryParse('$v') ?? fallback;

      return ClassworkPage(
        entries: entries,
        currentPage: toInt(paginator['current_page'], 1),
        lastPage: toInt(paginator['last_page'], 1),
      );
    } catch (error, stackTrace) {
      throw ErrorHandler.handle(error, stackTrace);
    }
  }
}
