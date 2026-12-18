import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';
import '../../../core/error/error_handler.dart';
import 'models/live_class.dart';

class LiveClassesRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<Map<String, List<LiveClass>>> getLiveClasses({required int studentId}) async {
    try {
      final response = await _apiClient.dio.get(
        '/parent/study-center/live-classes',
        queryParameters: {
          'student_id': studentId,
        },
      );

      final data = ResponseParser.asMap(response);

      final upcomingList = (data['upcoming_classes'] as List<dynamic>?)
          ?.map((e) => LiveClass.fromJson(e as Map<String, dynamic>))
          .toList() ?? [];

      final pastList = (data['past_classes'] as List<dynamic>?)
          ?.map((e) => LiveClass.fromJson(e as Map<String, dynamic>))
          .toList() ?? [];

      return {
        'upcoming_classes': upcomingList,
        'past_classes': pastList,
      };
    } catch (e, stackTrace) {
      throw ErrorHandler.handle(e, stackTrace);
    }
  }
}

final liveClassesRepositoryProvider = Provider<LiveClassesRepository>((ref) {
  return LiveClassesRepository();
});
