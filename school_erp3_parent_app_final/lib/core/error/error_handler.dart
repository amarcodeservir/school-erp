// lib/core/error/error_handler.dart
import 'package:flutter/foundation.dart';
import 'app_exception.dart';

/// Single seam through which every caught error flows.
///
/// Today it normalizes any thrown object into an [AppException] and logs it in
/// debug builds. It is intentionally the *only* place that knows how to report
/// errors, so a crash reporter (Crashlytics / Sentry) can be wired in later by
/// editing just this file — no call sites change.
class ErrorHandler {
  const ErrorHandler._();

  /// Normalize [error] into an [AppException] and log it.
  static AppException handle(Object error, [StackTrace? stackTrace]) {
    final exception = AppException.from(error, stackTrace);
    _report(exception);
    return exception;
  }

  /// Report a non-fatal error that has already been normalized.
  static void report(AppException exception) => _report(exception);

  static void _report(AppException exception) {
    if (kDebugMode) {
      debugPrint('⚠️ [ErrorHandler] $exception');
      if (exception.cause != null && exception.cause is! String) {
        debugPrint('   cause: ${exception.cause}');
      }
    }
    // TODO: forward `exception` to a crash reporter here when one is added.
  }
}
