// lib/shared/widgets/error_state_widget.dart
import 'package:flutter/material.dart';
import '../../core/error/app_exception.dart';

/// Consistent, type-driven error UI with a retry action.
///
/// Prefer passing the raw thrown [error] object (from a Riverpod
/// `error: (err, _)` branch); it is normalized via [AppException.from] so the
/// icon, message and whether to show "Try Again" all derive from the error
/// *type* rather than fragile string matching. The legacy [message]-only form
/// is still supported for any callers that only have a string.
class ErrorStateWidget extends StatelessWidget {
  final Object? error;
  final String? message;
  final VoidCallback onRetry;

  const ErrorStateWidget({
    super.key,
    this.error,
    this.message,
    required this.onRetry,
  }) : assert(error != null || message != null,
            'Provide either an error object or a message.');

  @override
  Widget build(BuildContext context) {
    final exception = error != null ? AppException.from(error!) : null;
    final type = exception?.type ?? AppErrorType.unknown;
    final displayMessage = exception?.message ??
        message ??
        'We encountered an error while fetching your data. Please try again.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _iconFor(type),
              size: 80,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              _titleFor(type),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              displayMessage,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey.shade600,
                  ),
            ),
            const SizedBox(height: 24),
            // A school-side restriction (admit card not released, result on
            // hold, fee dues…) can't be fixed by retrying — show a calm
            // "contact school" hint instead of a misleading "Try Again".
            if (type == AppErrorType.restricted)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.support_agent_rounded,
                      size: 18, color: Colors.grey.shade600),
                  const SizedBox(width: 8),
                  Text(
                    'Please contact the school office.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              )
            else
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(AppErrorType type) {
    switch (type) {
      case AppErrorType.noInternet:
        return Icons.wifi_off_rounded;
      case AppErrorType.timeout:
        return Icons.hourglass_empty_rounded;
      case AppErrorType.server:
        return Icons.cloud_off_rounded;
      case AppErrorType.unauthorized:
        return Icons.lock_outline_rounded;
      case AppErrorType.restricted:
        return Icons.lock_clock_rounded;
      case AppErrorType.notFound:
        return Icons.search_off_rounded;
      case AppErrorType.badResponse:
      case AppErrorType.unknown:
        return Icons.error_outline_rounded;
    }
  }

  String _titleFor(AppErrorType type) {
    switch (type) {
      case AppErrorType.noInternet:
        return 'No Connection';
      case AppErrorType.timeout:
        return 'Taking Too Long';
      case AppErrorType.server:
        return 'Server Problem';
      case AppErrorType.unauthorized:
        return 'Session Expired';
      case AppErrorType.restricted:
        return 'Not Available Yet';
      case AppErrorType.notFound:
        return 'Not Found';
      case AppErrorType.badResponse:
      case AppErrorType.unknown:
        return 'Oops! Something went wrong';
    }
  }
}
