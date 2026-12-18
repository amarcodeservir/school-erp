// lib/features/auth/presentation/auth_controller.dart
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import '../data/auth_repository.dart';
import '../data/user_model.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../../../core/auth/auth_providers.dart';
import '../../../core/auth/auth_notifier.dart';
import '../../../core/services/push_notification_service.dart';

/// Manages the login screen UI states.
enum LoginScreenState {
  otpRequest,   // DEFAULT: enter phone number
  otpVerify,    // Enter OTP code
  schoolPicker, // Multi-school disambiguation
  credentials,  // Password login (alternate)
}

/// Holds OTP-related UI state in a single immutable object.
@immutable
class OtpLoginState {
  final LoginScreenState screenState;
  final OtpRequestResult? metadata;
  final String identifier;
  final int? userId;
  final bool otpAvailable;

  const OtpLoginState({
    this.screenState = LoginScreenState.credentials,
    this.metadata,
    this.identifier = '',
    this.userId,
    this.otpAvailable = true,
  });

  OtpLoginState copyWith({
    LoginScreenState? screenState,
    OtpRequestResult? metadata,
    String? identifier,
    int? userId,
    bool? otpAvailable,
    bool clearMetadata = false,
    bool clearUserId = false,
  }) {
    return OtpLoginState(
      screenState: screenState ?? this.screenState,
      metadata: clearMetadata ? null : (metadata ?? this.metadata),
      identifier: identifier ?? this.identifier,
      userId: clearUserId ? null : (userId ?? this.userId),
      otpAvailable: otpAvailable ?? this.otpAvailable,
    );
  }
}

/// Notifier for OTP login UI state.
class OtpLoginNotifier extends Notifier<OtpLoginState> {
  @override
  OtpLoginState build() {
    // Check OTP availability on init
    _checkAvailability();
    return const OtpLoginState();
  }

  Future<void> _checkAvailability() async {
    final available = await AuthRepository().checkOtpAvailability();
    state = state.copyWith(
      otpAvailable: available,
      // If OTP was the default but isn't available, we'd switch,
      // but here password is the default anyway.
    );
  }

  void setScreenState(LoginScreenState s) =>
      state = state.copyWith(screenState: s);
  void setMetadata(OtpRequestResult? m) => state = state.copyWith(metadata: m);
  void setIdentifier(String id) => state = state.copyWith(identifier: id);
  void setUserId(int? id) => state = state.copyWith(userId: id);
  void setOtpAvailable(bool v) => state = state.copyWith(otpAvailable: v);
  void reset() => state = const OtpLoginState();
  void resetToOtpRequest() => state = const OtpLoginState();
}

final otpLoginProvider =
    NotifierProvider<OtpLoginNotifier, OtpLoginState>(OtpLoginNotifier.new);

final authControllerProvider = AsyncNotifierProvider<AuthController, User?>(() {
  return AuthController();
});

class AuthController extends AsyncNotifier<User?> {
  final AuthRepository _repository = AuthRepository();
  final SecureStorageService _storageService = SecureStorageService();

  @override
  FutureOr<User?> build() async {
    final user = await _storageService.readUser();
    if (user != null) {
      final config = await _storageService.readFirebaseConfig();
      if (config != null) {
        PushNotificationService.fcmInit(config);
      }
    }
    return user;
  }

  // =========================================================================
  // PASSWORD LOGIN (existing, preserved)
  // =========================================================================
  Future<void> login({
    required String username,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    try {
      final result = await _repository.login(
        username: username,
        password: password,
      );

      const allowedParentStudentTypes = ['parent', 'student'];
      if (!allowedParentStudentTypes.contains(result.user!.userType)) {
        throw 'Access Denied. Please use the Staff App for this account.';
      }

      await _storageService.saveSession(
        token: result.token!,
        user: result.user!,
        firebaseConfig: result.firebaseConfig,
        username: username,
        password: password,
      );

      await PushNotificationService.fcmInit(result.firebaseConfig);

      state = AsyncValue.data(result.user);
      AuthNotifier.instance.notifyAuthChanged();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  // =========================================================================
  // OTP LOGIN (new)
  // =========================================================================

  /// Step 1: Request OTP for a phone number or email.
  Future<void> requestOtpLogin(String identifier) async {
    state = const AsyncValue.loading();
    try {
      final result = await _repository.requestOtp(identifier: identifier);
      final otpNotifier = ref.read(otpLoginProvider.notifier);

      otpNotifier.setIdentifier(identifier);

      if (result.multipleAccounts && result.accounts != null) {
        otpNotifier.setMetadata(result);
        otpNotifier.setScreenState(LoginScreenState.schoolPicker);
        state = const AsyncValue.data(null);
        return;
      }

      if (result.otpSent) {
        otpNotifier.setMetadata(result);
        otpNotifier.setUserId(result.userId);
        otpNotifier.setScreenState(LoginScreenState.otpVerify);
      }

      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Step 1b: Send OTP for a specific user (after school picker selection).
  Future<void> requestOtpForUser(String identifier, int userId) async {
    state = const AsyncValue.loading();
    try {
      final otpNotifier = ref.read(otpLoginProvider.notifier);
      otpNotifier.setUserId(userId);

      final result = await _repository.resendOtp(
        identifier: identifier,
        userId: userId,
      );

      if (result.otpSent) {
        otpNotifier.setMetadata(result);
        otpNotifier.setScreenState(LoginScreenState.otpVerify);
      }

      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Step 2: Verify OTP and log in.
  Future<void> verifyOtpLogin(String identifier, String otp) async {
    state = const AsyncValue.loading();
    try {
      final userId = ref.read(otpLoginProvider).userId;
      final result = await _repository.verifyOtp(
        identifier: identifier,
        otp: otp,
        userId: userId,
      );

      const allowedTypes = ['parent', 'student'];
      if (!allowedTypes.contains(result.user!.userType)) {
        throw 'Access Denied. Please use the Staff App for this account.';
      }

      await _storageService.saveSession(
        token: result.token!,
        user: result.user!,
        firebaseConfig: result.firebaseConfig,
      );

      await PushNotificationService.fcmInit(result.firebaseConfig);

      state = AsyncValue.data(result.user);
      AuthNotifier.instance.notifyAuthChanged();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Resend OTP.
  Future<void> resendOtp() async {
    try {
      final otpState = ref.read(otpLoginProvider);

      final result = await _repository.resendOtp(
        identifier: otpState.identifier,
        userId: otpState.userId,
      );

      if (result.otpSent) {
        ref.read(otpLoginProvider.notifier).setMetadata(result);
      }
    } catch (e) {
      debugPrint('Resend OTP failed: $e');
      rethrow;
    }
  }

  // =========================================================================
  // FACE LOGIN (new)
  // =========================================================================

  Future<LoginResult> loginWithFace(List<double> faceVector) async {
    state = const AsyncValue.loading();
    try {
      final result = await _repository.loginWithFace(faceVector: faceVector);

      const allowedTypes = ['parent', 'student'];
      if (!allowedTypes.contains(result.user!.userType)) {
        throw 'Access Denied. Please use the Staff App for this account.';
      }

      await _storageService.saveSession(
        token: result.token!,
        user: result.user!,
        firebaseConfig: result.firebaseConfig,
      );

      await PushNotificationService.fcmInit(result.firebaseConfig);

      state = AsyncValue.data(result.user);
      AuthNotifier.instance.notifyAuthChanged();
      return result;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  // =========================================================================
  // BIOMETRIC LOGIN (existing, preserved)
  // =========================================================================
  Future<void> loginWithBiometrics() async {
    final bioService = ref.read(biometricServiceProvider);
    final isAvailable = await bioService.isBiometricAvailable();
    final isEnabled = await _storageService.isBiometricEnabled();

    if (!isAvailable || !isEnabled) {
      throw 'Biometric login is not enabled on this device.';
    }

    final authenticated = await bioService.authenticate();
    if (authenticated) {
      final creds = await _storageService.getStoredCredentials();
      if (creds != null) {
        await login(
          username: creds['username']!,
          password: creds['password']!,
        );
      } else {
        throw 'No stored credentials found. Please log in manually once.';
      }
    } else {
      throw 'Authentication failed.';
    }
  }

  Future<void> toggleBiometric(bool enable) async {
    if (enable) {
      final bioService = ref.read(biometricServiceProvider);
      final isAvailable = await bioService.isBiometricAvailable();
      if (!isAvailable) {
        throw 'Biometric hardware not available or not setup.';
      }

      final authenticated = await bioService.authenticate();
      if (authenticated) {
        await _storageService.setBiometricEnabled(true);
      } else {
        throw 'Authentication failed.';
      }
    } else {
      await _storageService.setBiometricEnabled(false);
    }
  }

  // =========================================================================
  // NAVIGATION HELPERS
  // =========================================================================
  void switchToPasswordLogin() {
    state = const AsyncValue.data(null);
    ref.read(otpLoginProvider.notifier).setScreenState(LoginScreenState.credentials);
  }

  void switchToOtpLogin() {
    state = const AsyncValue.data(null);
    ref.read(otpLoginProvider.notifier).setScreenState(LoginScreenState.otpRequest);
  }

  void goBackToOtpRequest() {
    state = const AsyncValue.data(null);
    ref.read(otpLoginProvider.notifier).resetToOtpRequest();
  }

  // =========================================================================
  // LOGOUT
  // =========================================================================
  Future<void> logout() async {
    try {
      await _repository.logout();
    } catch (e) {
      debugPrint("API logout failed: $e");
    } finally {
      await _storageService.deleteSession();
      state = const AsyncValue.data(null);
      ref.read(otpLoginProvider.notifier).reset();
      AuthNotifier.instance.notifyAuthChanged();
    }
  }
}
