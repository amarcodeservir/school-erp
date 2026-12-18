import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import 'package:school_erp_parent_app/core/api/api_client.dart';
import 'package:dio/dio.dart';

final changePasswordControllerProvider = AsyncNotifierProvider<ChangePasswordController, void>(
  ChangePasswordController.new,
);

class ChangePasswordController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {
    // Initial state is idle
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      try {
        final response = await ApiClient.instance.dio.post(
          '/change-password',
          data: {
            'current_password': currentPassword,
            'new_password': newPassword,
            'new_password_confirmation': confirmPassword,
          },
        );

        if (response.statusCode != 200) {
          throw response.data['message'] ?? 'Failed to update password';
        }
      } on DioException catch (e) {
        String errorMessage = 'An error occurred';
        if (e.response?.data != null) {
          if (e.response?.data['errors'] != null) {
            // Extract the first validation error
            final errors = e.response?.data['errors'] as Map<String, dynamic>;
            errorMessage = errors.values.first[0].toString();
          } else {
            errorMessage = e.response?.data['message'] ?? errorMessage;
          }
        }
        throw errorMessage;
      }
    });
  }
}
