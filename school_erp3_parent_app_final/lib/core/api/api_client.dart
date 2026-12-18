// lib/core/api/api_client.dart
import 'package:dio/dio.dart';
import 'package:go_router/go_router.dart'; // Import GoRouter
import '../config/app_config.dart';
import 'auth_interceptor.dart';

class ApiClient {
  // Make ApiClient a singleton
  ApiClient._internal(GoRouter router) {
    _dio = Dio(
      BaseOptions(
        // Single source of truth — set via --dart-define=API_ORIGIN=... at build.
        baseUrl: AppConfig.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: {
          'Accept': 'application/json',
        },
      ),
    );
    // Pass the router instance to the interceptor
    _dio.interceptors.add(AuthInterceptor(router));
  }

  static ApiClient? _instance;

  // Initialize the singleton instance
  static void initialize(GoRouter router) {
    _instance ??= ApiClient._internal(router);
  }

  // Getter to access the singleton instance
  static ApiClient get instance {
    if (_instance == null) {
      throw Exception("ApiClient has not been initialized. Call ApiClient.initialize() in main.");
    }
    return _instance!;
  }
  
  late final Dio _dio;
  Dio get dio => _dio;
}