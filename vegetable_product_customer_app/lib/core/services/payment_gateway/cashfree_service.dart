import 'dart:async';
import 'package:flutter_cashfree_pg_sdk/api/cferrorresponse/cferrorresponse.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/api/cftheme/cftheme.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfupi/cfupiutils.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import '../../utils/logger.dart';
import 'payment_result.dart';

/// Configuration for Cashfree Payment Gateway.
class CashfreeConfig {
  /// CFEnvironment.SANDBOX for UAT testing or CFEnvironment.PRODUCTION for live.
  final CFEnvironment environment;

  /// Default theme primary color (HEX string e.g. '#22C55E' or '#16A34A').
  final String primaryColorHex;

  /// Navigation bar text color (HEX string e.g. '#FFFFFF').
  final String textColorHex;

  /// Background color of payment view.
  final String backgroundColorHex;

  const CashfreeConfig({
    this.environment = CFEnvironment.SANDBOX,
    this.primaryColorHex = '#22C55E',
    this.textColorHex = '#FFFFFF',
    this.backgroundColorHex = '#FFFFFF',
  });

  CashfreeConfig copyWith({
    CFEnvironment? environment,
    String? primaryColorHex,
    String? textColorHex,
    String? backgroundColorHex,
  }) {
    return CashfreeConfig(
      environment: environment ?? this.environment,
      primaryColorHex: primaryColorHex ?? this.primaryColorHex,
      textColorHex: textColorHex ?? this.textColorHex,
      backgroundColorHex: backgroundColorHex ?? this.backgroundColorHex,
    );
  }
}

/// Service wrapping Cashfree Payment Gateway SDK (`flutter_cashfree_pg_sdk`).
/// Uses the recommended modern [CFWebCheckoutPayment] and UPI Intent utilities.
class CashfreeService {
  CashfreeConfig _config;
  final CFPaymentGatewayService _gatewayService = CFPaymentGatewayService();
  final CFUPIUtils _upiUtils = CFUPIUtils();
  Completer<PaymentResult>? _activeCompleter;

  CashfreeService({CashfreeConfig? config})
      : _config = config ?? const CashfreeConfig();

  CashfreeConfig get config => _config;

  void updateConfig(CashfreeConfig newConfig) {
    _config = newConfig;
  }

  /// Sets up SDK event listeners for payment verification and error handling.
  Future<void> _initCallbacks() async {
    try {
      await _gatewayService.setCallback(_onPaymentSuccess, _onPaymentError);
      logger.i('💳 [Cashfree] Callbacks registered successfully');
    } catch (e) {
      logger.w('⚠️ [Cashfree] Error binding callbacks: $e');
    }
  }

  /// Callback when Cashfree confirms payment completion.
  void _onPaymentSuccess(String orderId) {
    logger.i('💳 [Cashfree] Payment verified callback received for orderId: $orderId');
    if (_activeCompleter != null && !_activeCompleter!.isCompleted) {
      _activeCompleter!.complete(
        PaymentResult.success(
          gateway: PaymentGatewayType.cashfree,
          orderId: orderId,
          transactionId: orderId,
          message: 'Cashfree payment completed successfully',
        ),
      );
      _activeCompleter = null;
    }
  }

  /// Callback when Cashfree reports error or user cancellation.
  void _onPaymentError(CFErrorResponse errorResponse, String orderId) {
    final status = errorResponse.getStatus();
    final message = errorResponse.getMessage();
    final code = errorResponse.getCode();
    final type = errorResponse.getType();

    logger.w(
      '⚠️ [Cashfree] Payment error callback: status=$status, code=$code, '
      'type=$type, orderId=$orderId, message=$message',
    );

    if (_activeCompleter != null && !_activeCompleter!.isCompleted) {
      final isCancelled = (status?.toUpperCase() == 'CANCELLED') ||
          (code?.toUpperCase() == 'USER_DROPPED') ||
          (code?.toUpperCase() == 'PAYMENT_CANCELLED') ||
          (message?.toLowerCase().contains('cancel') ?? false);

      if (isCancelled) {
        _activeCompleter!.complete(
          PaymentResult.cancelled(
            gateway: PaymentGatewayType.cashfree,
            orderId: orderId,
            message: message ?? 'Payment was cancelled by user',
            rawResponse: {
              'status': status,
              'code': code,
              'type': type,
              'message': message,
            },
          ),
        );
      } else {
        _activeCompleter!.complete(
          PaymentResult.failed(
            gateway: PaymentGatewayType.cashfree,
            orderId: orderId,
            message: message ?? 'Payment failed on Cashfree',
            rawResponse: {
              'status': status,
              'code': code,
              'type': type,
              'message': message,
            },
          ),
        );
      }
      _activeCompleter = null;
    }
  }

  /// Initiates Cashfree Web Checkout (the modern official Flutter integration).
  /// Web Checkout supports all payment modes: UPI, Credit/Debit Cards, Net Banking, and Wallets.
  ///
  /// [orderId]: Cashfree Order ID generated by your backend.
  /// [paymentSessionId]: Payment session ID returned from Cashfree Order Creation API.
  /// [environment]: Optional override for Sandbox/Production.
  /// [themeColorHex]: Custom HEX color for navigation and buttons.
  Future<PaymentResult> startPayment({
    required String orderId,
    required String paymentSessionId,
    CFEnvironment? environment,
    String? themeColorHex,
  }) async {
    try {
      await _initCallbacks();

      final env = environment ?? _config.environment;
      final themeHex = themeColorHex ?? _config.primaryColorHex;

      logger.i(
        '💳 [Cashfree] Launching Web Checkout: orderId=$orderId, environment=$env',
      );

      final session = CFSessionBuilder()
          .setEnvironment(env)
          .setOrderId(orderId)
          .setPaymentSessionId(paymentSessionId)
          .build();

      final theme = CFThemeBuilder()
          .setNavigationBarBackgroundColorColor(themeHex)
          .setNavigationBarTextColor(_config.textColorHex)
          .setButtonBackgroundColor(themeHex)
          .setButtonTextColor(_config.textColorHex)
          .setBackgroundColor(_config.backgroundColorHex)
          .setPrimaryFont('Inter')
          .build();

      final payment = CFWebCheckoutPaymentBuilder()
          .setSession(session)
          .setTheme(theme)
          .build();

      _activeCompleter = Completer<PaymentResult>();

      _gatewayService.doPayment(payment);

      return await _activeCompleter!.future;
    } catch (e, stackTrace) {
      logger.e('❌ [Cashfree] doPayment exception: $e', stackTrace: stackTrace);
      _activeCompleter = null;
      return PaymentResult.failed(
        gateway: PaymentGatewayType.cashfree,
        orderId: orderId,
        message: 'Cashfree Payment Error: $e',
      );
    }
  }

  /// Returns installed UPI apps on the user's device via Cashfree SDK.
  Future<List<dynamic>> getInstalledUpiApps() async {
    try {
      final list = await _upiUtils.getUPIApps();
      return list ?? [];
    } catch (e) {
      logger.w('⚠️ [Cashfree] Error fetching UPI apps: $e');
      return [];
    }
  }
}
