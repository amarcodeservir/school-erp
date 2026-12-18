// lib/core/auth/auth_notifier.dart
// A ChangeNotifier that GoRouter listens to via refreshListenable.
// When notifyListeners() is called, GoRouter re-evaluates its redirect guard.
import 'package:flutter/foundation.dart';

class AuthNotifier extends ChangeNotifier {
  // Singleton to ensure GoRouter and AuthController share the same instance.
  static final AuthNotifier instance = AuthNotifier._();
  AuthNotifier._();

  /// Call this after login or logout to trigger GoRouter redirect re-evaluation.
  void notifyAuthChanged() {
    debugPrint('🔄 [AuthNotifier] Auth state changed — triggering router redirect.');
    notifyListeners();
  }
}
