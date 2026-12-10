import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:phonepe_payment_sdk/phonepe_payment_sdk.dart';
import '../../utils/logger.dart';
import 'payment_result.dart';

/// Configuration for PhonePe Payment Gateway.
class PhonePeConfig {
  /// 'SANDBOX' for UAT testing or 'PRODUCTION' for live transactions.
  final String environment;

  /// Merchant ID provided by PhonePe (e.g. 'PGTESTPAYUAT').
  final String merchantId;

  /// Flow ID / App ID to identify the user journey.
  /// Pass user ID or merchant journey ID.
  final String flowId;

  /// Custom iOS URL scheme configured in Info.plist for app redirection.
  final String appSchema;

  /// Whether to enable verbose native SDK logging.
  final bool enableLogging;

  /// Salt Key provided by PhonePe (used for sandbox test payload creation).
  final String? saltKey;

  /// Salt Index (typically "1").
  final String saltIndex;

  /// Callback or Webhook URL configured with PhonePe.
  final String? callbackUrl;

  const PhonePeConfig({
    this.environment = 'SANDBOX',
    this.merchantId = 'PGTESTPAYUAT',
    this.flowId = 'delivery_system_flow',
    this.appSchema = 'com.nsdelivery.customer',
    this.enableLogging = true,
    this.saltKey = '099eb0cd-02cf-4e2a-8aca-3e6c6aff0399',
    this.saltIndex = '1',
    this.callbackUrl = 'https://webhook.site/callback',
  });

  PhonePeConfig copyWith({
    String? environment,
    String? merchantId,
    String? flowId,
    String? appSchema,
    bool? enableLogging,
    String? saltKey,
    String? saltIndex,
    String? callbackUrl,
  }) {
    return PhonePeConfig(
      environment: environment ?? this.environment,
      merchantId: merchantId ?? this.merchantId,
      flowId: flowId ?? this.flowId,
      appSchema: appSchema ?? this.appSchema,
      enableLogging: enableLogging ?? this.enableLogging,
      saltKey: saltKey ?? this.saltKey,
      saltIndex: saltIndex ?? this.saltIndex,
      callbackUrl: callbackUrl ?? this.callbackUrl,
    );
  }
}

/// Service wrapping PhonePe Payment Gateway Flutter SDK.
class PhonePeService {
  PhonePeConfig _config;
  bool _isInitialized = false;

  PhonePeService({PhonePeConfig? config})
      : _config = config ?? const PhonePeConfig();

  bool get isInitialized => _isInitialized;
  PhonePeConfig get config => _config;

  /// Updates runtime configuration.
  void updateConfig(PhonePeConfig newConfig) {
    _config = newConfig;
    _isInitialized = false;
  }

  /// Initializes PhonePe SDK using `PhonePePaymentSdk.init(...)`.
  Future<bool> init({PhonePeConfig? config}) async {
    if (config != null) {
      _config = config;
    }

    try {
      logger.i(
        '💳 [PhonePe] Initializing SDK: environment=${_config.environment}, '
        'merchantId=${_config.merchantId}, flowId=${_config.flowId}',
      );

      final isSuccess = await PhonePePaymentSdk.init(
        _config.environment,
        _config.merchantId,
        _config.flowId,
        _config.enableLogging,
      );

      _isInitialized = isSuccess == true;
      logger.i('💳 [PhonePe] Initialization result: $_isInitialized');
      return _isInitialized;
    } catch (e, stackTrace) {
      logger.e('❌ [PhonePe] Initialization failed: $e', stackTrace: stackTrace);
      _isInitialized = false;
      return false;
    }
  }

  /// Starts a transaction using a server-generated Base64 payload.
  ///
  /// [base64Payload]: Base64-encoded JSON transaction payload.
  /// [appSchema]: Custom app URL scheme for redirection (optional, defaults to config).
  /// [orderId]: Identifier for the order/payment for tracing.
  Future<PaymentResult> startTransactionWithPayload({
    required String base64Payload,
    String? appSchema,
    String? orderId,
  }) async {
    if (!_isInitialized) {
      final initialized = await init();
      if (!initialized) {
        return PaymentResult.failed(
          gateway: PaymentGatewayType.phonepe,
          orderId: orderId,
          message: 'PhonePe SDK initialization failed',
        );
      }
    }

    final schema = appSchema ?? _config.appSchema;

    try {
      logger.i('💳 [PhonePe] Starting transaction: orderId=$orderId, appSchema=$schema');

      final response = await PhonePePaymentSdk.startTransaction(
        base64Payload,
        schema,
      );

      return _processSdkResponse(response, orderId);
    } catch (e, stackTrace) {
      logger.e('❌ [PhonePe] Transaction exception: $e', stackTrace: stackTrace);
      return PaymentResult.failed(
        gateway: PaymentGatewayType.phonepe,
        orderId: orderId,
        message: 'PhonePe Transaction Error: $e',
      );
    }
  }

  /// Initiates a transaction by constructing payload client-side (for Sandbox testing or fallback).
  ///
  /// [amountInRupees]: Amount in INR (converted to paise).
  /// [transactionId]: Unique transaction ID.
  /// [userId]: User identifier.
  /// [mobileNumber]: Customer phone number.
  /// [orderId]: Associated order identifier.
  Future<PaymentResult> startTestTransaction({
    required double amountInRupees,
    required String transactionId,
    required String userId,
    String mobileNumber = '',
    String? orderId,
  }) async {
    final int amountInPaise = (amountInRupees * 100).round();

    final payload = {
      'merchantId': _config.merchantId,
      'merchantTransactionId': transactionId,
      'merchantUserId': userId,
      'amount': amountInPaise,
      'callbackUrl': _config.callbackUrl ?? 'https://webhook.site/callback',
      'mobileNumber': mobileNumber,
      'paymentInstrument': {
        'type': 'PAY_PAGE',
      },
    };

    final String jsonString = json.encode(payload);
    final String base64Payload = base64.encode(utf8.encode(jsonString));

    return startTransactionWithPayload(
      base64Payload: base64Payload,
      appSchema: _config.appSchema,
      orderId: orderId ?? transactionId,
    );
  }

  /// Calculates SHA256 checksum if required for testing:
  /// Formula: SHA256(base64Body + apiEndPoint + saltKey) + "###" + saltIndex
  String calculateChecksum({
    required String base64Body,
    String apiEndPoint = '/pg/v1/pay',
  }) {
    final saltKey = _config.saltKey ?? '';
    final stringToHash = '$base64Body$apiEndPoint$saltKey';
    final digest = sha256.convert(utf8.encode(stringToHash));
    return '$digest###${_config.saltIndex}';
  }

  /// Fetches installed UPI apps on Android (e.g., GPay, PhonePe, Paytm).
  Future<List<Map<String, dynamic>>> getInstalledUpiAppsForAndroid() async {
    if (!Platform.isAndroid) return [];

    try {
      final rawApps = await PhonePePaymentSdk.getUpiAppsForAndroid();
      if (rawApps != null && rawApps.isNotEmpty) {
        final List<dynamic> list = json.decode(rawApps);
        return list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
      }
    } catch (e) {
      logger.w('⚠️ [PhonePe] Could not fetch Android UPI apps: $e');
    }
    return [];
  }

  /// Fetches installed UPI apps on iOS.
  Future<List<String>> getInstalledUpiAppsForIOS() async {
    if (!Platform.isIOS) return [];

    try {
      final list = await PhonePePaymentSdk.getInstalledUpiAppsForiOS();
      if (list != null) {
        return list.map((e) => e.toString()).toList();
      }
    } catch (e) {
      logger.w('⚠️ [PhonePe] Could not fetch iOS UPI apps: $e');
    }
    return [];
  }

  /// Maps PhonePe SDK response map to [PaymentResult].
  PaymentResult _processSdkResponse(
    Map<dynamic, dynamic>? response,
    String? orderId,
  ) {
    if (response == null) {
      return PaymentResult.cancelled(
        gateway: PaymentGatewayType.phonepe,
        orderId: orderId,
        message: 'Transaction incomplete or cancelled by user',
      );
    }

    final map = Map<String, dynamic>.from(response);
    final String status = map['status']?.toString().toUpperCase() ?? '';
    final String? error = map['error']?.toString();

    logger.i('💳 [PhonePe] Response status: $status, raw: $map');

    if (status == 'SUCCESS') {
      return PaymentResult.success(
        gateway: PaymentGatewayType.phonepe,
        orderId: orderId,
        transactionId: map['transactionId']?.toString() ?? orderId,
        message: 'PhonePe payment completed successfully',
        rawResponse: map,
      );
    } else if (status == 'PENDING') {
      return PaymentResult.pending(
        gateway: PaymentGatewayType.phonepe,
        orderId: orderId,
        transactionId: map['transactionId']?.toString(),
        message: 'Payment is pending confirmation from your bank',
        rawResponse: map,
      );
    } else if (status == 'FAILURE' || status == 'FAILED') {
      return PaymentResult.failed(
        gateway: PaymentGatewayType.phonepe,
        orderId: orderId,
        transactionId: map['transactionId']?.toString(),
        message: error ?? 'Payment failed on PhonePe',
        rawResponse: map,
      );
    } else {
      return PaymentResult.cancelled(
        gateway: PaymentGatewayType.phonepe,
        orderId: orderId,
        transactionId: map['transactionId']?.toString(),
        message: error ?? 'Payment was cancelled or interrupted: $status',
        rawResponse: map,
      );
    }
  }
}
