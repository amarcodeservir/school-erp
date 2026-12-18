// lib/features/digital_evaluation/data/osm_repository.dart
import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';
import '../../../core/error/error_handler.dart';
import 'models/osm_sheet.dart';

/// Data access for Digital Evaluation (OSM) results.
///
/// The evaluated copy is a SERVER-rendered PDF; the app only downloads the
/// bytes (auth token is attached by the Dio interceptor) and previews them.
/// Every call is funnelled through [ErrorHandler] so callers see typed
/// `AppException`s only.
class OsmRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<List<OsmSheetListItem>> getSheets({required int studentId}) async {
    try {
      final response = await _apiClient.dio.get(
        '/parent/osm',
        queryParameters: {'student_id': studentId},
      );
      return ResponseParser.dataMapList(response)
          .map(OsmSheetListItem.fromJson)
          .toList();
    } catch (error, stackTrace) {
      throw ErrorHandler.handle(error, stackTrace);
    }
  }

  /// Download the server-rendered evaluated-copy PDF as raw bytes.
  Future<Uint8List> downloadEvaluatedPdf({
    required int studentId,
    required int sheetId,
  }) async {
    try {
      final response = await _apiClient.dio.get<List<int>>(
        '/parent/osm/$sheetId/pdf',
        queryParameters: {'student_id': studentId},
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data ?? const []);
    } catch (error, stackTrace) {
      throw ErrorHandler.handle(error, stackTrace);
    }
  }
}
