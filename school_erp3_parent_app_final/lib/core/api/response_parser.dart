// lib/core/api/response_parser.dart
import 'package:dio/dio.dart';
import '../error/app_exception.dart';

/// Helpers that validate the *shape* of an API response before reading it.
///
/// Previously the app did `response.data['data']` directly. When the backend
/// crashed and returned an HTML error page (a `String`) or `null`, that index
/// threw a `TypeError`/`NoSuchMethodError` that bypassed all Dio error handling.
/// These helpers turn that failure mode into a typed [AppException] instead, so
/// the UI can show a friendly message and a retry button.
class ResponseParser {
  const ResponseParser._();

  /// The whole body must be a JSON object. Used for `Model.fromJson(body)`.
  static Map<String, dynamic> asMap(Response response) {
    final data = response.data;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw _badShape(response, 'a JSON object');
  }

  /// The body must be a JSON object containing a `data` key. Returns the raw
  /// value at `data` (caller knows whether it's a List or Map).
  static dynamic dataField(Response response) {
    final body = asMap(response);
    if (!body.containsKey('data')) {
      throw _badShape(response, 'a "data" field');
    }
    return body['data'];
  }

  /// `data` must be a JSON array. Returns it as `List<dynamic>`.
  static List<dynamic> dataList(Response response) {
    final value = dataField(response);
    if (value is List) return value;
    throw _badShape(response, 'a list of items');
  }

  /// `data` must be a JSON object. Returns it as `Map<String, dynamic>`.
  static Map<String, dynamic> dataMap(Response response) {
    final value = dataField(response);
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw _badShape(response, 'an object');
  }

  /// `data` must be a JSON array of objects. Returns `List<Map<String, dynamic>>`.
  static List<Map<String, dynamic>> dataMapList(Response response) {
    final list = dataList(response);
    return list
        .map((e) => e is Map<String, dynamic>
            ? e
            : Map<String, dynamic>.from(e as Map))
        .toList();
  }

  static AppException _badShape(Response response, String expected) {
    return AppException(
      AppErrorType.badResponse,
      'We received an unexpected response from the server. Please try again.',
      statusCode: response.statusCode,
      cause:
          'Expected $expected at ${response.requestOptions.uri} but got '
          '${response.data.runtimeType}.',
    );
  }
}
