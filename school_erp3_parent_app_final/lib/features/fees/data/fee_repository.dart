import 'dart:typed_data';
import 'package:dio/dio.dart'; // Required for FormData
import '../../../core/api/api_client.dart';
import '../../../core/api/response_parser.dart';
import 'models/fee_models.dart';
import '../../../core/error/error_handler.dart';

class FeeRepository {
  final ApiClient _apiClient = ApiClient.instance;

  Future<FeeData> getFeeData({required int studentId}) async {
    final response = await _apiClient.dio.get(
      '/parent/fees',
      queryParameters: {'student_id': studentId},
    );
    return FeeData.fromJson(ResponseParser.asMap(response));
  }

  Future<List<Map<String, dynamic>>> getPaymentHistory({required int studentId}) async {
    final response = await _apiClient.dio.get(
      '/parent/fees/history',
      queryParameters: {'student_id': studentId},
    );
    return ResponseParser.dataMapList(response);
  }

  // ✅ ADDED: Create Order Method
  Future<Map<String, dynamic>> createOrder({required int studentFeeId, required double amount, String? phoneNumber}) async {
    final data = <String, dynamic>{
      'student_fee_id': studentFeeId,
      'amount': amount,
      'native': 1, // Force JSON response from backend
    };
    if (phoneNumber != null && phoneNumber.isNotEmpty) {
      data['phone_number'] = phoneNumber;
    }

    final response = await _apiClient.dio.post(
      '/parent/fees/create-order',
      data: data,
      options: Options(
        headers: {
          'Accept': 'application/json',
        },
      ),
    );
    return ResponseParser.asMap(response);
  }

  // ✅ ADDED: M-Pesa Status Polling
  Future<Map<String, dynamic>> checkMpesaStatus({required String orderId}) async {
    final response = await _apiClient.dio.post(
      '/parent/fees/mpesa-status',
      data: {'order_id': orderId},
    );
    return ResponseParser.asMap(response);
  }

  // ✅ ADDED: Upload Proof Method
  Future<void> uploadProof({required String orderId, required String utr, required String filePath}) async {
    final formData = FormData.fromMap({
      'order_id': orderId,
      'transaction_ref': utr,
      'proof_file': await MultipartFile.fromFile(filePath),
    });

    await _apiClient.dio.post('/parent/fees/upload-proof', data: formData);
  }

  /// Download the server-rendered fee receipt PDF as bytes.
  /// Only available for offline payments (FeeDeposit records).
  Future<Uint8List> downloadReceiptPdf({
    required int studentId,
    required int feeDepositId,
  }) async {
    try {
      final response = await _apiClient.dio.get<List<int>>(
        '/parent/fees/receipt/$feeDepositId/pdf',
        queryParameters: {'student_id': studentId},
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data ?? const []);
    } catch (error, stackTrace) {
      throw ErrorHandler.handle(error, stackTrace);
    }
  }
}