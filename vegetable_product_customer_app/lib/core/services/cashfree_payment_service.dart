import 'package:flutter_cashfree_pg_sdk/api/cferrorresponse/cferrorresponse.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfexceptions.dart';

import '../utils/logger.dart';

/// Cashfree Environment
enum CashfreeEnvironment {
  sandbox,
  production,
}

/// Result model for Cashfree payment initiation & verification callback.
class CashfreePaymentResult {
  final bool success;
  final String? orderId;
  final String? message;

  const CashfreePaymentResult._({
    required this.success,
    this.orderId,
    this.message,
  });

  factory CashfreePaymentResult.success({required String orderId}) =>
      CashfreePaymentResult._(
        success: true,
        orderId: orderId,
      );

  factory CashfreePaymentResult.failure(String message, {String? orderId}) =>
      CashfreePaymentResult._(
        success: false,
        orderId: orderId,
        message: message,
      );
}

/// Cashfree Payment Service
///
/// Wraps the [flutter_cashfree_pg_sdk] WebView-based checkout matching the implementation in mahacharger.
class CashfreePaymentService {
  CashfreePaymentService._internal();

  static final CashfreePaymentService _instance =
      CashfreePaymentService._internal();

  /// Singleton instance
  factory CashfreePaymentService() => _instance;

  final CFPaymentGatewayService _gatewayService = CFPaymentGatewayService();

  void Function(String orderId)? _onVerifyPayment;
  void Function(CashfreePaymentResult result)? _onPaymentError;

  bool _callbacksRegistered = false;

  /// Registers [onPaymentVerify] and [onPaymentError] callbacks with the
  /// Cashfree SDK. Call this before triggering any payment.
  void setCallbacks({
    required void Function(String orderId) onPaymentVerify,
    required void Function(CashfreePaymentResult result) onPaymentError,
  }) {
    _onVerifyPayment = onPaymentVerify;
    _onPaymentError = onPaymentError;

    _gatewayService.setCallback(_handleVerifyPayment, _handleError);
    _callbacksRegistered = true;

    logger.d('[CashfreePaymentService] Callbacks registered.');
  }

  /// Builds a [CFSession], creates the [CFWebCheckoutPayment] object, and
  /// calls [CFPaymentGatewayService.doPayment] to open the WebView checkout.
  Future<CashfreePaymentResult> doPayment({
    required String orderId,
    required String paymentSessionId,
    required CashfreeEnvironment environment,
  }) async {
    if (!_callbacksRegistered) {
      const msg =
          '[CashfreePaymentService] Callbacks not set. Call setCallbacks() first.';
      logger.w(msg);
      return CashfreePaymentResult.failure(msg, orderId: orderId);
    }

    try {
      final session = _buildSession(
        orderId: orderId,
        paymentSessionId: paymentSessionId,
        environment: environment,
      );

      if (session == null) {
        const msg = '[CashfreePaymentService] Failed to build CFSession.';
        logger.e(msg);
        return CashfreePaymentResult.failure(msg, orderId: orderId);
      }

      final cfWebCheckout =
          CFWebCheckoutPaymentBuilder().setSession(session).build();

      _gatewayService.doPayment(cfWebCheckout);

      logger.i(
          '[CashfreePaymentService] doPayment initiated – orderId=$orderId');
      return CashfreePaymentResult.success(orderId: orderId);
    } on CFException catch (e) {
      logger.e('[CashfreePaymentService] CFException: ${e.message}');
      return CashfreePaymentResult.failure(
        e.message,
        orderId: orderId,
      );
    } catch (e, st) {
      logger.e(
        '[CashfreePaymentService] Unexpected error',
        error: e,
        stackTrace: st,
      );
      return CashfreePaymentResult.failure(
        'Unexpected error: $e',
        orderId: orderId,
      );
    }
  }

  /// Builds a [CFSession] from the supplied order details.
  CFSession? _buildSession({
    required String orderId,
    required String paymentSessionId,
    required CashfreeEnvironment environment,
  }) {
    try {
      final cfEnvironment = environment == CashfreeEnvironment.sandbox
          ? CFEnvironment.SANDBOX
          : CFEnvironment.PRODUCTION;

      return CFSessionBuilder()
          .setEnvironment(cfEnvironment)
          .setOrderId(orderId)
          .setPaymentSessionId(paymentSessionId)
          .build();
    } on CFException catch (e) {
      logger.e(
          '[CashfreePaymentService] _buildSession CFException: ${e.message}');
      return null;
    }
  }

  void _handleVerifyPayment(String orderId) {
    logger.i(
        '[CashfreePaymentService] verifyPayment callback – orderId=$orderId');
    _onVerifyPayment?.call(orderId);
  }

  void _handleError(CFErrorResponse errorResponse, String orderId) {
    final message = errorResponse.getMessage() ?? 'Unknown Cashfree error.';
    logger.e(
      '[CashfreePaymentService] onError – orderId=$orderId | message=$message',
    );
    _onPaymentError?.call(
      CashfreePaymentResult.failure(message, orderId: orderId),
    );
  }
}
