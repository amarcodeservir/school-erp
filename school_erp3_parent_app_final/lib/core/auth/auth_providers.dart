// lib/core/auth/auth_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'biometric_service.dart';

final biometricServiceProvider = Provider<BiometricService>((ref) {
  return BiometricService();
});
