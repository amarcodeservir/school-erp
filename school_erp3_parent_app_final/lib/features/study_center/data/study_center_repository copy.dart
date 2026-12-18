// lib/features/study_center/data/study_center_repository.dart
import '../../../core/api/api_client.dart';
import 'models/general_material_group.dart';
import 'models/syllabus_topic.dart';
import 'package:url_launcher/url_launcher.dart';

class StudyCenterRepository {
  final ApiClient _apiClient = ApiClient();

  Future<List<SyllabusTopic>> getSyllabus({required int studentId}) async {
    try {
      final response = await _apiClient.dio.get(
        '/parent/study-center/syllabus',
        queryParameters: {'student_id': studentId},
      );
      return (response.data['data'] as List)
          .map((json) => SyllabusTopic.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      rethrow;
    }
  }

  Future<List<GeneralMaterialGroup>> getGeneralStudyMaterials({required int studentId}) async {
    try {
      final response = await _apiClient.dio.get(
        '/parent/study-center/materials',
        queryParameters: {'student_id': studentId},
      );
      return (response.data['data'] as List)
          .map((json) => GeneralMaterialGroup.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      rethrow;
    }
  }

  // Helper to open study materials
  Future<void> openStudyMaterial(String content, String type) async {
    final uri = Uri.parse(content);

    try {
      // Use LaunchMode.externalApplication for files and web links
      // This attempts to open the URL in an external app (browser, YouTube app, PDF viewer)
      final bool launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        // If external app fails, try opening as a webview (for links)
        if (type == 'link') {
          final bool launchedWebView = await launchUrl(uri, mode: LaunchMode.inAppWebView);
          if (!launchedWebView) {
             throw 'Could not open the link in any available application or browser.';
          }
        } else {
          // For files, if external app fails, we can't do much more.
          throw 'Could not find an application to open this $type file.';
        }
      }
    } catch (e) {
      // Catch any errors from launchUrl itself or our custom throws
      throw 'Failed to open material: $e';
    }
  }
}