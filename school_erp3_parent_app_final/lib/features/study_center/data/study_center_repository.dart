// lib/features/study_center/data/study_center_repository.dart
import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';
import 'models/general_material_group.dart';
import 'models/syllabus_topic.dart';
import 'package:url_launcher/url_launcher.dart'; // For opening files/links

class StudyCenterRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<List<SyllabusTopic>> getSyllabus({required int studentId, String? searchQuery}) async {
    final response = await _apiClient.dio.get(
      '/parent/study-center/syllabus',
      queryParameters: {
        'student_id': studentId,
        if (searchQuery != null && searchQuery.isNotEmpty) 'search': searchQuery,
      },
    );
    return ResponseParser.dataList(response)
        .map((json) => SyllabusTopic.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<List<GeneralMaterialGroup>> getGeneralStudyMaterials({required int studentId, String? searchQuery}) async {
    final response = await _apiClient.dio.get(
      '/parent/study-center/materials',
      queryParameters: {
        'student_id': studentId,
        if (searchQuery != null && searchQuery.isNotEmpty) 'search': searchQuery,
      },
    );
    return ResponseParser.dataList(response)
        .map((json) => GeneralMaterialGroup.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  // Reverted: Use url_launcher for both 'file' and 'link' externally
  Future<void> openStudyMaterial(String content) async {
    final uri = Uri.parse(content);
    try {
      final bool launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        throw 'Could not open: $content';
      }
    } catch (e) {
      throw 'Failed to open material: $e';
    }
  }
}