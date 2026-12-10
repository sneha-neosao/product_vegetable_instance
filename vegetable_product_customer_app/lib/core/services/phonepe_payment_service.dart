import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:phonepe_payment_sdk/phonepe_payment_sdk.dart';
import 'package:url_launcher/url_launcher.dart';

import '../utils/logger.dart';

/// PhonePe Environment
enum PhonePeEnvironment {
  sandbox,
  production,
}

/// Token Result model
class PhonePeTokenResult {
  final bool success;
  final String? accessToken;
  final int? expiresIn;
  final String? tokenType;
  final String? errorMessage;

  const PhonePeTokenResult._({
    required this.success,
    this.accessToken,
    this.expiresIn,
    this.tokenType,
    this.errorMessage,
  });

  factory PhonePeTokenResult.success({
    required String accessToken,
    int? expiresIn,
    String? tokenType,
  }) =>
      PhonePeTokenResult._(
        success: true,
        accessToken: accessToken,
        expiresIn: expiresIn,
        tokenType: tokenType,
      );

  factory PhonePeTokenResult.failure(String message) =>
      PhonePeTokenResult._(
        success: false,
        errorMessage: message,
      );
}

/// Result model for Initiate Payment
class PhonePePayResult {
  final bool success;
  final String? merchantTransactionId;
  final String? redirectUrl;
  final String? intentUrl;
  final String? instrumentType;
  final String? responseCode;
  final String? message;
  final Map<String, dynamic>? rawData;

  const PhonePePayResult._({
    required this.success,
    this.merchantTransactionId,
    this.redirectUrl,
    this.intentUrl,
    this.instrumentType,
    this.responseCode,
    this.message,
    this.rawData,
  });

  factory PhonePePayResult.success({
    required String merchantTransactionId,
    String? redirectUrl,
    String? intentUrl,
    String? instrumentType,
    String? responseCode,
    String? message,
    Map<String, dynamic>? rawData,
  }) =>
      PhonePePayResult._(
        success: true,
        merchantTransactionId: merchantTransactionId,
        redirectUrl: redirectUrl,
        intentUrl: intentUrl,
        instrumentType: instrumentType,
        responseCode: responseCode,
        message: message,
        rawData: rawData,
      );

  factory PhonePePayResult.failure(String message, {String? responseCode}) =>
      PhonePePayResult._(
        success: false,
        message: message,
        responseCode: responseCode,
      );
}

/// Result model for Payment Status check
class PhonePeStatusResult {
  final bool success;
  final String? merchantTransactionId;
  final String? transactionId;
  final String? state; // e.g. COMPLETED, PENDING, FAILED
  final String? responseCode;
  final double? amountInRupees;
  final String? paymentInstrumentType;
  final String? message;
  final Map<String, dynamic>? rawData;

  const PhonePeStatusResult._({
    required this.success,
    this.merchantTransactionId,
    this.transactionId,
    this.state,
    this.responseCode,
    this.amountInRupees,
    this.paymentInstrumentType,
    this.message,
    this.rawData,
  });

  factory PhonePeStatusResult.success({
    required String merchantTransactionId,
    String? transactionId,
    required String state,
    required String responseCode,
    double? amountInRupees,
    String? paymentInstrumentType,
    String? message,
    Map<String, dynamic>? rawData,
  }) =>
      PhonePeStatusResult._(
        success: true,
        merchantTransactionId: merchantTransactionId,
        transactionId: transactionId,
        state: state,
        responseCode: responseCode,
        amountInRupees: amountInRupees,
        paymentInstrumentType: paymentInstrumentType,
        message: message,
        rawData: rawData,
      );

  factory PhonePeStatusResult.failure(String message, {String? responseCode}) =>
      PhonePeStatusResult._(
        success: false,
        message: message,
        responseCode: responseCode,
      );
}

/// Production-ready PhonePe Payment Gateway Service Class replicating mahacharger.
class PhonePePaymentService {
  final Dio _dio;
  final String clientId;
  final String clientSecret;
  final int saltIndex;
  final PhonePeEnvironment environment;

  String? _cachedAccessToken;
  DateTime? _tokenExpiryTime;
  bool _isSdkInitialized = false;

  PhonePePaymentService({
    Dio? dio,
    this.clientId = 'PGTESTPAYUAT',
    this.clientSecret = '099eb0cd-02cf-4e2a-8aca-3e6c6aff0399',
    this.saltIndex = 1,
    this.environment = PhonePeEnvironment.sandbox,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 30),
                receiveTimeout: const Duration(seconds: 30),
                validateStatus: (status) => status != null && status < 500,
              ),
            );

  static final PhonePePaymentService instance = PhonePePaymentService();

  String get baseUrl {
    switch (environment) {
      case PhonePeEnvironment.sandbox:
        return 'https://api-preprod.phonepe.com/apis/pg-sandbox';
      case PhonePeEnvironment.production:
        return 'https://api.phonepe.com/apis/hermes';
    }
  }

  /// Generates the `X-VERIFY` header value for request payloads.
  String generateChecksum(String base64Payload, String apiPath) {
    final String dataToHash = '$base64Payload$apiPath$clientSecret';
    final List<int> bytes = utf8.encode(dataToHash);
    final Digest digest = sha256.convert(bytes);
    return '${digest.toString()}###$saltIndex';
  }

  /// Generates the `X-VERIFY` header value for GET Status requests.
  String generateStatusChecksum(
      String merchantId, String merchantTransactionId) {
    final String apiPath = '/pg/v1/status/$merchantId/$merchantTransactionId';
    final String dataToHash = '$apiPath$clientSecret';
    final List<int> bytes = utf8.encode(dataToHash);
    final Digest digest = sha256.convert(bytes);
    return '${digest.toString()}###$saltIndex';
  }

  /// Fetches or retrieves a valid cached OAuth access token from PhonePe.
  Future<PhonePeTokenResult> getAccessToken({bool forceRefresh = false}) async {
    if (!forceRefresh &&
        _cachedAccessToken != null &&
        _tokenExpiryTime != null &&
        DateTime.now().isBefore(_tokenExpiryTime!)) {
      return PhonePeTokenResult.success(accessToken: _cachedAccessToken!);
    }

    try {
      final String tokenEndpoint = '$baseUrl/v1/oauth/token';
      logger.i('[PhonePeService] Requesting OAuth token from $tokenEndpoint');

      final response = await _dio.post(
        tokenEndpoint,
        data: {
          'grant_type': 'client_credentials',
          'client_id': clientId,
          'client_secret': clientSecret,
          'client_version': '1',
        },
        options: Options(
          headers: {
            'Content-Type': 'application/x-www-form-urlencoded',
          },
        ),
      );

      if (response.statusCode == 200 && response.data != null) {
        final Map<String, dynamic> data =
            response.data is String ? jsonDecode(response.data) : response.data;

        final String? accessToken = data['access_token'] as String?;
        final int expiresIn = (data['expires_in'] as int?) ?? 3600;
        final String? tokenType = data['token_type'] as String?;

        if (accessToken != null && accessToken.isNotEmpty) {
          _cachedAccessToken = accessToken;
          _tokenExpiryTime =
              DateTime.now().add(Duration(seconds: expiresIn - 60));

          logger.i('[PhonePeService] OAuth token retrieved successfully.');
          return PhonePeTokenResult.success(
            accessToken: accessToken,
            expiresIn: expiresIn,
            tokenType: tokenType,
          );
        }
      }

      final String msg =
          response.data?['message']?.toString() ?? 'Failed to obtain access token.';
      logger.e('[PhonePeService] OAuth Token Error: $msg');
      return PhonePeTokenResult.failure(msg);
    } catch (e) {
      logger.e('[PhonePeService] OAuth Token Exception: $e');
      return PhonePeTokenResult.failure(e.toString());
    }
  }

  /// Initializes PhonePe Flutter SDK.
  Future<bool> initSdk({
    String? environmentStr,
    String? merchantId,
    String? flowId,
    String? appId,
    bool enableLogging = true,
  }) async {
    try {
      final env = environmentStr ??
          (environment == PhonePeEnvironment.sandbox ? 'SANDBOX' : 'PRODUCTION');
      final mId = merchantId ?? clientId;
      logger.i('[PhonePeService] Initializing PhonePe SDK (env: $env, mId: $mId)');

      final isSuccess = await PhonePePaymentSdk.init(
        env,
        mId,
        flowId ?? 'FLOW_${DateTime.now().millisecondsSinceEpoch}',
        enableLogging,
      );

      _isSdkInitialized = isSuccess;
      logger.i('[PhonePeService] PhonePe SDK initialized: $_isSdkInitialized');
      return _isSdkInitialized;
    } catch (e) {
      logger.e('[PhonePeService] Failed to initialize PhonePe SDK: $e');
      return false;
    }
  }

  /// Launches payment via PhonePe SDK or Web/UPI URL.
  Future<PhonePePayResult> openCheckout({
    required String orderCode,
    String? token,
    String? checkoutUrl,
    String? base64Payload,
    String appSchema = 'com.nsdelivery.customer',
  }) async {
    try {
      if (base64Payload != null && base64Payload.isNotEmpty) {
        if (!_isSdkInitialized) {
          await initSdk();
        }
        final rawResponse = await PhonePePaymentSdk.startTransaction(
          base64Payload,
          appSchema,
        );

        if (rawResponse != null && rawResponse['status'] == 'SUCCESS') {
          return PhonePePayResult.success(
            merchantTransactionId: orderCode,
            responseCode: 'SUCCESS',
            message: 'PhonePe checkout finished.',
            rawData: Map<String, dynamic>.from(rawResponse),
          );
        }
      }

      if (checkoutUrl != null && checkoutUrl.isNotEmpty) {
        final launched = await launchPaymentUrl(checkoutUrl);
        if (launched) {
          return PhonePePayResult.success(
            merchantTransactionId: orderCode,
            redirectUrl: checkoutUrl,
            message: 'Checkout URL launched successfully',
          );
        }
      }

      return PhonePePayResult.failure('PhonePe checkout parameters are missing.');
    } catch (e) {
      logger.e('[PhonePeService] Error during openCheckout: $e');
      return PhonePePayResult.failure('PhonePe SDK Error: $e');
    }
  }

  /// Launches the PhonePe web payment page or deep-link intent URL.
  Future<bool> launchPaymentUrl(
    String url, {
    LaunchMode mode = LaunchMode.inAppBrowserView,
  }) async {
    try {
      final Uri uri = Uri.parse(url);
      logger.i('[PhonePeService] Launching payment URL: $url with mode $mode');
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri, mode: mode);
      } else {
        logger.e('[PhonePeService] Could not launch payment URL: $url');
        return false;
      }
    } catch (e) {
      logger.e('[PhonePeService] Error launching payment URL: $e');
      return false;
    }
  }

  /// Checks the current status of a payment transaction with PhonePe.
  Future<PhonePeStatusResult> checkTransactionStatus(
    String merchantTransactionId,
  ) async {
    try {
      final String apiPath = '/pg/v1/status/$clientId/$merchantTransactionId';
      final String fullUrl = '$baseUrl$apiPath';
      final String checksum =
          generateStatusChecksum(clientId, merchantTransactionId);

      final tokenRes = await getAccessToken();

      final Map<String, String> headers = {
        'Content-Type': 'application/json',
        'X-VERIFY': checksum,
        'X-MERCHANT-ID': clientId,
        if (tokenRes.success && tokenRes.accessToken != null)
          'Authorization': 'Bearer ${tokenRes.accessToken}',
      };

      logger.i('[PhonePeService] Checking status for Txn: $merchantTransactionId');

      final response = await _dio.get(
        fullUrl,
        options: Options(headers: headers),
      );

      final Map<String, dynamic> body =
          response.data is String ? jsonDecode(response.data) : response.data;

      final bool success = body['success'] as bool? ?? false;
      final String code = body['code']?.toString() ?? '';
      final String msg = body['message']?.toString() ?? '';
      final Map<String, dynamic>? data = body['data'] as Map<String, dynamic>?;

      if (success && data != null) {
        final String state = data['state']?.toString() ?? '';
        final int? amountPaise = data['amount'] as int?;
        final double? amountInRupees =
            amountPaise != null ? amountPaise / 100.0 : null;

        return PhonePeStatusResult.success(
          merchantTransactionId: merchantTransactionId,
          transactionId: data['transactionId']?.toString(),
          state: state,
          responseCode: code,
          amountInRupees: amountInRupees,
          message: msg,
          rawData: body,
        );
      }

      return PhonePeStatusResult.failure(msg, responseCode: code);
    } catch (e) {
      logger.e('[PhonePeService] Status Check Exception: $e');
      return PhonePeStatusResult.failure(e.toString());
    }
  }
}
