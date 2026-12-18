// lib/features/fees/presentation/native_payment_handler.dart

import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:flutterwave_standard/flutterwave.dart';
import 'package:flutter_paypal_payment/flutter_paypal_payment.dart';
import 'package:payu_checkoutpro_flutter/payu_checkoutpro_flutter.dart';
import 'package:payu_checkoutpro_flutter/PayUConstantKeys.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:flutter_cashfree_pg_sdk/api/cferrorresponse/cferrorresponse.dart';
import 'package:school_erp_parent_app/core/api/api_client.dart';
import 'package:school_erp_parent_app/core/config/app_config.dart';

class NativePaymentHandler {
  final Razorpay _razorpay = Razorpay();
  final Function(bool success, String message) onResult;

  NativePaymentHandler({required this.onResult}) {
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handleRazorpaySuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handleRazorpayError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleRazorpayExternalWallet);
  }

  void dispose() {
    _razorpay.clear();
  }

  // --- RAZORPAY ---
  void startRazorpay(Map<String, dynamic> data) {
    final options = {
      'key': data['credentials']['key_id'],
      'amount': (data['amount'] * 100).toInt(), // Amount in paise
      'name': 'School Fee Payment',
      'order_id': data['order_id'],
      'description': 'Fee Payment for Student',
      'timeout': 300, // 5 minutes
      'prefill': {
        'contact': '',
        'email': '',
      }
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      onResult(false, 'Razorpay initialization failed: $e');
    }
  }

  void _handleRazorpaySuccess(PaymentSuccessResponse response) async {
    // Send signature to backend for server-side verification
    await _verifyWithBackend(
      orderId: response.orderId!,
      paymentId: response.paymentId!,
      provider: 'razorpay',
      extraData: {
        'razorpay_signature': response.signature ?? '',
      },
    );
  }

  void _handleRazorpayError(PaymentFailureResponse response) {
    onResult(false, 'Payment Failed: ${response.message ?? "Unknown error"}');
  }

  void _handleRazorpayExternalWallet(ExternalWalletResponse response) {
    onResult(false, 'External wallet selected: ${response.walletName}');
  }

  // --- STRIPE ---
  Future<void> startStripe(Map<String, dynamic> data) async {
    try {
      // 1. Initialize Payment Sheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: data['credentials']['client_secret'],
          merchantDisplayName: 'School ERP',
          style: ThemeMode.light,
        ),
      );

      // 2. Present Payment Sheet
      await Stripe.instance.presentPaymentSheet();

      // 3. Verify with backend
      await _verifyWithBackend(
        orderId: data['order_id'],
        paymentId: data['order_id'], // Stripe uses PI, but we track by our Order ID
        provider: 'stripe',
      );
    } catch (e) {
      if (e is StripeException) {
        onResult(false, 'Stripe Error: ${e.error.localizedMessage}');
      } else {
        onResult(false, 'Stripe Error: $e');
      }
    }
  }

  // --- FLUTTERWAVE ---
  void startFlutterwave(BuildContext context, Map<String, dynamic> data) async {
    try {
      final String publicKey = data['credentials']['key_id'];
      final String currency = data['currency'] ?? 'INR';
      final String amount = data['amount'].toString();
      final String orderId = data['order_id'];

      // Note: In a real app, you'd get these from the state or profile
      const String customerEmail = "parent@projectworlds.com"; 
      const String customerName = "Test Parent";

      final Customer customer = Customer(
        name: customerName,
        email: customerEmail,
        phoneNumber: "",
      );

      final Flutterwave flutterwave = Flutterwave(
        publicKey: publicKey,
        currency: currency,
        redirectUrl: "${AppConfig.baseUrl}/parent/fees/payment-success",
        txRef: orderId,
        amount: amount,
        customer: customer,
        paymentOptions: "card, payattitude, ussd, barcode",
        customization: Customization(title: "School Fee Payment"),
        isTestMode: publicKey.startsWith('FLWPUBK_TEST'),
      );

      final ChargeResponse response = await flutterwave.charge(context);
      if (response.status == "success") {
        await _verifyWithBackend(
          orderId: orderId,
          paymentId: response.transactionId ?? orderId,
          provider: 'flutterwave',
        );
      } else {
        onResult(false, 'Payment Result: ${response.status ?? "Cancelled"}');
      }
    } catch (e) {
      onResult(false, 'Flutterwave Error: $e');
    }
  }

  // --- PAYPAL ---
  void startPaypal(BuildContext context, Map<String, dynamic> data) {
    try {
      final String clientId = data['credentials']['key_id'];
      final String clientSecret = data['credentials']['key_secret'] ?? '';
      final String amount = data['amount'].toString();
      final String currency = data['currency'] ?? 'USD';
      final String orderId = data['order_id'];

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (BuildContext context) => PaypalCheckoutView(
            sandboxMode: clientId.toLowerCase().contains('sandbox'),
            clientId: clientId,
            secretKey: clientSecret,
            note: "Contact us for any queries.",
            onSuccess: (Map params) async {
              await _verifyWithBackend(
                orderId: orderId,
                paymentId: params['paymentId'] ?? orderId,
                provider: 'paypal',
              );
            },
            onError: (error) {
              onResult(false, "PayPal Error: $error");
            },
            onCancel: () {
              onResult(false, "PayPal Payment Cancelled");
            },
            transactions: [
              {
                "amount": {
                  "total": amount,
                  "currency": currency,
                  "details": {
                    "subtotal": amount,
                    "shipping": '0',
                    "shipping_discount": 0
                  }
                },
                "description": "School Fee Payment",
                "item_list": {
                  "items": [
                    {
                      "name": "Fee Payment",
                      "quantity": 1,
                      "price": amount,
                      "currency": currency
                    }
                  ],
                }
              }
            ],
          ),
        ),
      );
    } catch (e) {
      onResult(false, 'PayPal Initialization Error: $e');
    }
  }

  // --- PAYU MONEY (India) ---
  void startPayuMoney(BuildContext context, Map<String, dynamic> data) {
    try {
      final Map<String, dynamic>? payuParams = data['payu_params'] != null
          ? Map<String, dynamic>.from(data['payu_params'])
          : null;

      if (payuParams == null) {
        onResult(false, 'PayU Money: Missing payment parameters.');
        return;
      }

      final String merchantKey = payuParams['key'] ?? '';
      final bool isProduction = data['is_production'] ?? false;

      // Build the payment params for PayU SDK (v1.4.4 API)
      final payUPaymentParams = {
        PayUPaymentParamKey.key: merchantKey,
        PayUPaymentParamKey.amount: payuParams['amount'],
        PayUPaymentParamKey.productInfo: payuParams['productinfo'] ?? 'Fee Payment',
        PayUPaymentParamKey.firstName: payuParams['firstname'] ?? 'Parent',
        PayUPaymentParamKey.email: payuParams['email'] ?? 'parent@school.com',
        PayUPaymentParamKey.phone: payuParams['phone'] ?? '',
        PayUPaymentParamKey.ios_surl: payuParams['surl'] ?? '',
        PayUPaymentParamKey.ios_furl: payuParams['furl'] ?? '',
        PayUPaymentParamKey.android_surl: payuParams['surl'] ?? '',
        PayUPaymentParamKey.android_furl: payuParams['furl'] ?? '',
        PayUPaymentParamKey.environment:
            isProduction ? '0' : '1', // 0=production, 1=test
        PayUPaymentParamKey.transactionId: payuParams['txnid'] ?? '',
        PayUPaymentParamKey.userCredential:
            '$merchantKey:${payuParams['email'] ?? 'parent@school.com'}',
        // UDF fields must be nested inside additionalParam
        PayUPaymentParamKey.additionalParam: {
          PayUAdditionalParamKeys.udf1: payuParams['udf1'] ?? '',
          PayUAdditionalParamKeys.udf2: payuParams['udf2'] ?? '',
          PayUAdditionalParamKeys.udf3: payuParams['udf3'] ?? '',
          PayUAdditionalParamKeys.udf4: payuParams['udf4'] ?? '',
          PayUAdditionalParamKeys.udf5: payuParams['udf5'] ?? '',
        },
      };

      // Initialize PayU Checkout Pro
      final payUCheckoutPro = PayUCheckoutProFlutter(
        _PayUCallbackHandler(
          orderId: payuParams['txnid'] ?? '',
          onResult: onResult,
          verifyWithBackend: _verifyWithBackend,
        ),
      );

      payUCheckoutPro.openCheckoutScreen(
        payUPaymentParams: payUPaymentParams,
        payUCheckoutProConfig: {
          PayUCheckoutProConfigKeys.showExitConfirmationOnPaymentScreen: true,
          PayUCheckoutProConfigKeys.showExitConfirmationOnCheckoutScreen: true,
          PayUCheckoutProConfigKeys.merchantName: 'School ERP',
          PayUCheckoutProConfigKeys.paymentModesOrder: [
            {PayUPaymentTypeKeys.nb: PayUPaymentTypeKeys.nb},
            {PayUPaymentTypeKeys.upi: PayUPaymentTypeKeys.upi},
            {PayUPaymentTypeKeys.card: PayUPaymentTypeKeys.card},
            {PayUPaymentTypeKeys.wallet: PayUPaymentTypeKeys.wallet},
          ],
        },
      );
    } catch (e) {
      onResult(false, 'PayU Money Initialization Error: $e');
    }
  }

  // --- CASHFREE ---
  void startCashfree(BuildContext context, Map<String, dynamic> data) {
    try {
      final String paymentSessionId = data['payment_session_id'] ?? '';
      final String orderId = data['order_id'] ?? '';
      final bool isProduction = data['is_production'] ?? false;

      if (paymentSessionId.isEmpty || orderId.isEmpty) {
        onResult(false, 'Cashfree: Missing payment session data.');
        return;
      }

      // Initialize Cashfree callbacks
      final cfPaymentGateway = CFPaymentGatewayService();
      cfPaymentGateway.setCallback(
        // On verification needed (success path)
        (String verifyOrderId) async {
          await _verifyWithBackend(
            orderId: verifyOrderId,
            paymentId: verifyOrderId,
            provider: 'cashfree',
          );
        },
        // On failure
        (CFErrorResponse errorResponse, String failedOrderId) {
          onResult(false, 'Cashfree Error: ${errorResponse.getMessage()}');
        },
      );

      // Build session
      final session = CFSessionBuilder()
          .setEnvironment(isProduction
              ? CFEnvironment.PRODUCTION
              : CFEnvironment.SANDBOX)
          .setOrderId(orderId)
          .setPaymentSessionId(paymentSessionId)
          .build();

      // Build web checkout payment (replaces deprecated CFDropCheckoutPaymentBuilder)
      final payment = CFWebCheckoutPaymentBuilder()
          .setSession(session)
          .build();

      // Launch payment
      cfPaymentGateway.doPayment(payment);
    } catch (e) {
      onResult(false, 'Cashfree Initialization Error: $e');
    }
  }

  // --- COMMON VERIFICATION ---
  Future<void> _verifyWithBackend({
    required String orderId,
    required String paymentId,
    required String provider,
    Map<String, dynamic>? extraData,
  }) async {
    try {
      final Map<String, dynamic> requestData = {
        'order_id': orderId,
        'payment_id': paymentId,
        'provider': provider,
      };

      // Merge any provider-specific verification data (e.g., razorpay_signature)
      if (extraData != null) {
        requestData.addAll(extraData);
      }

      final response = await ApiClient.instance.dio.post(
        '/parent/fees/verify-payment',
        data: requestData,
      );

      if (response.data['success'] == true) {
        onResult(true, 'Payment Successful!');
      } else {
        // 200 with success:false means pending_verification — not an error
        onResult(false, response.data['message'] ?? 'Payment verification pending.');
      }
    } catch (e) {
      onResult(false, 'Verification failed during backend sync: $e');
    }
  }
}

/// Internal callback handler for PayU CheckoutPro SDK.
/// Implements PayUCheckoutProProtocol to handle hash generation and payment callbacks.
class _PayUCallbackHandler implements PayUCheckoutProProtocol {
  final String orderId;
  final Function(bool success, String message) onResult;
  final Future<void> Function({
    required String orderId,
    required String paymentId,
    required String provider,
  }) verifyWithBackend;

  _PayUCallbackHandler({
    required this.orderId,
    required this.onResult,
    required this.verifyWithBackend,
  });

  @override
  generateHash(Map response) async {
    // The hash is generated server-side and passed in payu_params.
    // For the SDK's hash generation requests, we call the backend.
    try {
      final hashResponse = await ApiClient.instance.dio.post(
        '/parent/fees/generate-payu-hash',
        data: response,
      );

      if (hashResponse.data != null) {
        // Return the hash map to the SDK
        // The response should contain the hash values the SDK expects
        return hashResponse.data;
      }
    } catch (e) {
      onResult(false, 'Hash generation failed: $e');
    }
    return null;
  }

  @override
  onPaymentSuccess(dynamic response) async {
    final payuResponse = response as Map<dynamic, dynamic>?;
    final paymentId = payuResponse?['payuResponse']?['mihpayid']?.toString() ?? orderId;

    await verifyWithBackend(
      orderId: orderId,
      paymentId: paymentId,
      provider: 'payumoney',
    );
  }

  @override
  onPaymentFailure(dynamic response) {
    onResult(false, 'PayU Payment Failed');
  }

  @override
  onPaymentCancel(Map? response) {
    onResult(false, 'PayU Payment Cancelled');
  }

  @override
  onError(Map? response) {
    onResult(false, 'PayU Error: ${response?['errorMessage'] ?? 'Unknown error'}');
  }
}
