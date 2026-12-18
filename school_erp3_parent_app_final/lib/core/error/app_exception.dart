// lib/core/error/app_exception.dart
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';

/// Broad categories of failures the app can surface to the user.
/// Screens/widgets switch on this to pick an icon, message and whether a
/// "Try Again" action makes sense.
enum AppErrorType {
  noInternet,
  timeout,
  server,
  unauthorized,

  /// The request was understood but the school has blocked this document/data
  /// for now — e.g. admit card not released, result on hold, fee dues, or a
  /// scheduled release in the future (HTTP 403 with a business reason).
  /// Unlike [unauthorized] this must NOT log the user out, and "Try Again"
  /// won't help — the parent needs to contact the school.
  restricted,

  notFound,
  badResponse,
  unknown,
}

/// A single, typed error type that every failure in the app is normalized into.
///
/// Repositories, interceptors and the UI all speak [AppException] instead of
/// raw [DioException]s, `TypeError`s or random strings. This guarantees the
/// user always sees a friendly message and never a raw stack trace / cast error.
class AppException implements Exception {
  final AppErrorType type;

  /// User-facing, friendly message. Safe to show directly in the UI.
  final String message;

  /// HTTP status code when the failure came from a server response.
  final int? statusCode;

  /// The original error this was created from (for logging only — never shown).
  final Object? cause;
  final StackTrace? stackTrace;

  const AppException(
    this.type,
    this.message, {
    this.statusCode,
    this.cause,
    this.stackTrace,
  });

  /// Normalize any thrown object into an [AppException].
  ///
  /// - already an [AppException] -> returned as-is
  /// - [DioException] -> delegated to [AppException.fromDio]
  /// - everything else (cast/parse `TypeError`, `FormatException`, plain
  ///   strings, etc.) -> a generic "unexpected response" error.
  factory AppException.from(Object error, [StackTrace? stackTrace]) {
    if (error is AppException) return error;
    if (error is DioException) return AppException.fromDio(error);

    // A bare String is occasionally thrown in this codebase (e.g.
    // "No student selected."). Preserve it as the message.
    if (error is String) {
      return AppException(
        AppErrorType.unknown,
        error,
        cause: error,
        stackTrace: stackTrace,
      );
    }

    if (error is SocketException) {
      return AppException(
        AppErrorType.noInternet,
        _noInternetMessage,
        cause: error,
        stackTrace: stackTrace,
      );
    }

    // TypeError / NoSuchMethodError / FormatException from parsing a body that
    // wasn't the JSON shape we expected (e.g. backend returned an HTML error
    // page). This is the case the app previously crashed on.
    return AppException(
      AppErrorType.badResponse,
      _badResponseMessage,
      cause: error,
      stackTrace: stackTrace,
    );
  }

  /// Map a Dio failure onto a typed, friendly [AppException].
  factory AppException.fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return AppException(
          AppErrorType.timeout,
          'The server is taking too long to respond. Please try again.',
          cause: e,
          stackTrace: e.stackTrace,
        );

      case DioExceptionType.connectionError:
        return AppException(
          AppErrorType.noInternet,
          _noInternetMessage,
          cause: e,
          stackTrace: e.stackTrace,
        );

      case DioExceptionType.badCertificate:
        return AppException(
          AppErrorType.server,
          'Could not establish a secure connection to the school server.',
          cause: e,
          stackTrace: e.stackTrace,
        );

      case DioExceptionType.cancel:
        // Most commonly our own interceptor rejecting because there is no token.
        return AppException(
          AppErrorType.unauthorized,
          'Your session has expired. Please log in again.',
          cause: e,
          stackTrace: e.stackTrace,
        );

      case DioExceptionType.badResponse:
        return _fromStatus(e);

      case DioExceptionType.unknown:
        if (e.error is SocketException) {
          return AppException(
            AppErrorType.noInternet,
            _noInternetMessage,
            cause: e,
            stackTrace: e.stackTrace,
          );
        }
        return AppException(
          AppErrorType.unknown,
          _genericMessage,
          cause: e,
          stackTrace: e.stackTrace,
        );
    }
  }

  static AppException _fromStatus(DioException e) {
    final status = e.response?.statusCode;
    final serverMessage = _extractServerMessage(e.response?.data);

    if (status == 401) {
      return AppException(
        AppErrorType.unauthorized,
        'Your session has expired. Please log in again.',
        statusCode: status,
        cause: e,
        stackTrace: e.stackTrace,
      );
    }
    if (status == 403) {
      // A 403 in this app is almost always a school-side gate (admit card not
      // released, result withheld / on hold, fee dues, scheduled release) — NOT
      // an auth failure. Surface the server's reason so the parent knows to
      // contact the school office, and never force a logout.
      return AppException(
        AppErrorType.restricted,
        serverMessage ??
            'This isn\'t available right now. Please contact the school office.',
        statusCode: status,
        cause: e,
        stackTrace: e.stackTrace,
      );
    }
    if (status == 404) {
      return AppException(
        AppErrorType.notFound,
        serverMessage ?? 'The requested information could not be found.',
        statusCode: status,
        cause: e,
        stackTrace: e.stackTrace,
      );
    }
    if (status == 422) {
      // Validation errors — prefer the server's specific message.
      return AppException(
        AppErrorType.badResponse,
        serverMessage ?? 'Please check the information you entered.',
        statusCode: status,
        cause: e,
        stackTrace: e.stackTrace,
      );
    }
    if (status != null && status >= 500) {
      return AppException(
        AppErrorType.server,
        'The school server ran into a problem. Please try again in a little while.',
        statusCode: status,
        cause: e,
        stackTrace: e.stackTrace,
      );
    }
    return AppException(
      AppErrorType.badResponse,
      serverMessage ?? _badResponseMessage,
      statusCode: status,
      cause: e,
      stackTrace: e.stackTrace,
    );
  }

  /// Pull a human-readable message out of a JSON error body, when present.
  /// Handles Laravel-style `{ "message": ... }` and
  /// `{ "errors": { field: [msg] } }` shapes. Returns null for HTML/other bodies.
  static String? _extractServerMessage(dynamic data) {
    // For PDF / file downloads the request uses ResponseType.bytes, so an error
    // body comes back as raw bytes (List<int>); a few endpoints also hand back a
    // JSON string. Decode either into a Map before reading the message.
    if (data is List<int>) {
      try {
        data = jsonDecode(utf8.decode(data));
      } catch (_) {
        return null;
      }
    } else if (data is String) {
      try {
        data = jsonDecode(data);
      } catch (_) {
        return null;
      }
    }

    if (data is! Map) return null;
    final errors = data['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final first = errors.values.first;
      if (first is List && first.isNotEmpty) return first.first.toString();
      return first.toString();
    }
    final error = data['error'];
    if (error is String && error.isNotEmpty) return error;
    final message = data['message'];
    if (message is String && message.isNotEmpty) return message;
    return null;
  }

  static const String _noInternetMessage =
      'Could not connect to the school server. Please check your internet connection.';
  static const String _badResponseMessage =
      'We received an unexpected response from the server. Please try again.';
  static const String _genericMessage =
      'Something went wrong. Please try again.';

  @override
  String toString() =>
      'AppException(${type.name}, status: $statusCode, message: $message)';
}
