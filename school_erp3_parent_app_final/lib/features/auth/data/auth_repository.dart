// lib/features/auth/data/auth_repository.dart

import 'dart:convert';
import 'package:dio/dio.dart';
import '../../../core/api/api_client.dart';
import '../../../core/storage/secure_storage_service.dart';
import 'user_model.dart';
import '../../../core/services/push_notification_service.dart';

/// Result from the standard password login OR OTP verify.
class LoginResult {
  final bool otpRequired;
  final String? token;
  final User? user;
  final Map<String, dynamic>? firebaseConfig;
  final double? confidence;

  LoginResult({
    required this.otpRequired,
    this.token,
    this.user,
    this.firebaseConfig,
    this.confidence,
  });
}

/// Result from OTP request (step 1).
class OtpRequestResult {
  final bool otpSent;
  final bool multipleAccounts;
  final List<String> channels;
  final String? maskedContact;
  final int expiresIn;
  final int resendCooldown;
  final int? userId;
  final List<AccountInfo>? accounts;
  final String? error;

  OtpRequestResult({
    required this.otpSent,
    this.multipleAccounts = false,
    this.channels = const [],
    this.maskedContact,
    this.expiresIn = 300,
    this.resendCooldown = 60,
    this.userId,
    this.accounts,
    this.error,
  });
}

/// Account info for multi-school picker.
class AccountInfo {
  final int userId;
  final String schoolName;
  final String userType;

  AccountInfo({
    required this.userId,
    required this.schoolName,
    required this.userType,
  });

  factory AccountInfo.fromJson(Map<String, dynamic> json) {
    return AccountInfo(
      userId: json['user_id'] as int,
      schoolName: json['school_name'] as String,
      userType: json['user_type'] as String,
    );
  }
}

class AuthRepository {
  final ApiClient _apiClient = ApiClient.instance;

  /// Cache the resolved per-school branding embedded in a login response so the
  /// next cold start themes the app for the user's school. Fire-and-forget and
  /// fully guarded — branding is cosmetic and must never affect login (plan N4).
  void _cacheBranding(Map<String, dynamic> data) {
    try {
      final branding = data['branding'];
      if (branding is Map) {
        SecureStorageService().saveBrandingRaw(jsonEncode(branding));
      }
    } catch (_) {
      // ignore — login proceeds regardless
    }
  }

  // =========================================================================
  // =========================================================================
  // CHECK OTP AVAILABILITY
  // =========================================================================
  Future<bool> checkOtpAvailability() async {
    try {
      final response = await _apiClient.dio.get('/otp-login/check');
      return response.data['otp_available'] as bool? ?? false;
    } catch (e) {
      return false; // Default to hidden if check fails
    }
  }

  // =========================================================================
  // EXISTING: Password-based login (kept intact)
  // =========================================================================
  Future<LoginResult> login({
    required String username,
    required String password,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/login',
        data: {
          'username': username,
          'password': password,
          'device_name': 'mobile_app',
        },
      );

      if (response.statusCode == 200) {
        if (response.data is! Map) {
          throw 'Server returned invalid format (Expected JSON Object, got ${response.data.runtimeType}). Check API URL.';
        }

        final token = response.data['token'] as String;
        final user = User.fromJson(response.data['user']);
        final firebaseConfig =
            response.data['firebase_config'] as Map<String, dynamic>?;
        _cacheBranding(response.data as Map<String, dynamic>);

        return LoginResult(
          otpRequired: false,
          token: token,
          user: user,
          firebaseConfig: firebaseConfig,
        );
      } else {
        throw 'Login failed. Please try again.';
      }
    } on DioException catch (e) {
      final responseData = e.response?.data;
      if (responseData is Map && responseData.containsKey('errors')) {
        throw responseData['errors'].values.first[0];
      }
      throw responseData?['message'] ?? 'An unknown error occurred.';
    } catch (e) {
      if (e is String) rethrow;
      throw 'Could not connect to the server. Please check your internet connection.';
    }
  }

  // =========================================================================
  // NEW: Passwordless OTP Login
  // =========================================================================

  /// Step 1: Request OTP for a phone number or email.
  Future<OtpRequestResult> requestOtp({required String identifier}) async {
    try {
      final response = await _apiClient.dio.post(
        '/otp-login/request',
        data: {
          'identifier': identifier,
          'app': 'parent',
        },
      );
      final data = response.data as Map<String, dynamic>;

      if (data['multiple_accounts'] == true) {
        final accounts = (data['accounts'] as List)
            .map((a) => AccountInfo.fromJson(a as Map<String, dynamic>))
            .toList();
        return OtpRequestResult(
          otpSent: false,
          multipleAccounts: true,
          accounts: accounts,
        );
      }

      return OtpRequestResult(
        otpSent: data['otp_sent'] as bool? ?? false,
        channels: List<String>.from(data['channels'] ?? []),
        maskedContact: data['masked_contact'] as String?,
        expiresIn: data['expires_in'] as int? ?? 300,
        resendCooldown: data['resend_cooldown'] as int? ?? 60,
        userId: data['user_id'] as int?,
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final data = e.response?.data;
      if (data is Map && data.containsKey('error')) {
        throw data['error'];
      }
      throw 'API Error [$status] on ${e.requestOptions.uri}: ${e.message}';
    } catch (e) {
      if (e is String) rethrow;
      throw 'Connection Error: ${e.toString()}';
    }
  }

  /// Step 2: Verify OTP and get auth token.
  Future<LoginResult> verifyOtp({
    required String identifier,
    required String otp,
    int? userId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/otp-login/verify',
        data: {
          'identifier': identifier,
          'otp': otp,
          'app': 'parent',
          if (userId != null) 'user_id': userId,
        },
      );
      final data = response.data as Map<String, dynamic>;
      final token = data['token'] as String;
      final user = User.fromJson(data['user']);
      final firebaseConfig =
          data['firebase_config'] as Map<String, dynamic>?;
      _cacheBranding(data);

      return LoginResult(
        otpRequired: false,
        token: token,
        user: user,
        firebaseConfig: firebaseConfig,
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data.containsKey('error')) {
        throw data['error'];
      }
      throw 'OTP verification failed. Please try again.';
    } catch (e) {
      if (e is String) rethrow;
      throw 'Could not connect to the server.';
    }
  }

  /// Resend OTP with cooldown.
  Future<OtpRequestResult> resendOtp({
    required String identifier,
    int? userId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/otp-login/resend',
        data: {
          'identifier': identifier,
          'app': 'parent',
          if (userId != null) 'user_id': userId,
        },
      );
      final data = response.data as Map<String, dynamic>;

      return OtpRequestResult(
        otpSent: data['otp_sent'] as bool? ?? false,
        channels: List<String>.from(data['channels'] ?? []),
        maskedContact: data['masked_contact'] as String?,
        expiresIn: data['expires_in'] as int? ?? 300,
        resendCooldown: data['resend_cooldown'] as int? ?? 60,
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data.containsKey('error')) {
        throw data['error'];
      }
      throw 'Could not resend OTP.';
    } catch (e) {
      if (e is String) rethrow;
      throw 'Could not connect to the server.';
    }
  }

  // =========================================================================
  // FACE LOGIN (new)
  // =========================================================================

  Future<void> enrollFace({
    required List<double> faceVector,
    String? snapshotBase64,
  }) async {
    try {
      await _apiClient.dio.post(
        '/face/enroll',
        data: {
          'face_vector': faceVector,
          'snapshot': snapshotBase64,
        },
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data.containsKey('error')) {
        throw data['error'];
      }
      throw 'Failed to enroll face. Please try again.';
    } catch (e) {
      throw 'Could not connect to the server.';
    }
  }

  Future<LoginResult> loginWithFace({
    required List<double> faceVector,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/face/login',
        data: {
          'face_vector': faceVector,
        },
      );

      final data = response.data as Map<String, dynamic>;
      final token = data['token'] as String;
      final user = User.fromJson(data['user']);
      final firebaseConfig = data['firebase_config'] as Map<String, dynamic>?;
      final confidence = (data['confidence'] as num?)?.toDouble();
      _cacheBranding(data);

      return LoginResult(
        otpRequired: false,
        token: token,
        user: user,
        firebaseConfig: firebaseConfig,
        confidence: confidence,
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data.containsKey('error')) {
        throw data['error'];
      }
      throw 'Face login failed. Face not recognized or not enrolled.';
    } catch (e) {
      throw 'Could not connect to the server.';
    }
  }

  Future<Map<String, dynamic>> checkFaceStatus() async {
    try {
      final response = await _apiClient.dio.get('/face/status');
      return response.data as Map<String, dynamic>;
    } catch (e) {
      return {'enrolled': false, 'face_login_enabled': false};
    }
  }

  Future<bool> checkFaceAvailability() async {
    try {
      final response = await _apiClient.dio.get('/face/check');
      return response.data['face_login_enabled'] == true;
    } catch (e) {
      throw 'checkFaceAvailability failed: $e';
    }
  }

  Future<void> logout() async {
    try {
      await PushNotificationService.unregister();
      await _apiClient.dio.post('/logout');
    } catch (e) {
      print('API logout failed: $e');
    }
  }
}