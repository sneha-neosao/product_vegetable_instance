import '../utils/logger.dart';
import '../../remote/models/checkout_model/checkout_model.dart';
import 'cashfree_payment_service.dart';
import 'phonepe_payment_service.dart';

import 'payment_gateway/payment_result.dart';
export 'payment_gateway/payment_result.dart' show PaymentGatewayType;

/// Orchestrates routing and execution across multiple payment gateways (PhonePe, Cashfree, etc.).
///
/// Flow:
/// 1. Order Settings API (`/web/order_settings/list`) is fetched on Cart Page.
/// 2. [determineGatewayFromOrderSettings] detects the active gateway (`is_active: true`).
/// 3. When checkout proceeds, [PaymentOrchestratorService.openPaymentCheckout] routes
///    to the corresponding gateway SDK/flow.
class PaymentOrchestratorService {
  PaymentOrchestratorService._();

  static final PaymentOrchestratorService instance =
      PaymentOrchestratorService._();

  /// Factory constructor to support GetIt registration and DI.
  factory PaymentOrchestratorService() => instance;

  /// Determines the active payment gateway from [OrderSettingsModel].
  PaymentGatewayType determineGatewayFromOrderSettings(
      OrderSettingsModel? settings) {
    if (settings == null) {
      logger.d('[PaymentOrchestrator] No settings provided, defaulting to PhonePe');
      return PaymentGatewayType.phonepe;
    }

    final activeGateway = settings.activeGateway;
    if (activeGateway != null) {
      final name = activeGateway.gatewayName.toLowerCase().trim();
      logger.i('[PaymentOrchestrator] Active gateway detected: "$name" (${activeGateway.displayTitle})');

      if (name.contains('cashfree')) {
        return PaymentGatewayType.cashfree;
      }
      if (name.contains('phonepe')) {
        return PaymentGatewayType.phonepe;
      }
      if (name.contains('razorpay')) {
        return PaymentGatewayType.razorpay;
      }
      if (name.contains('stripe')) {
        return PaymentGatewayType.stripe;
      }
    }

    // Fallback: check online enabled vs COD
    if (settings.isOnlineEnabled) {
      for (final g in settings.paymentGateways) {
        final gName = g.gatewayName.toLowerCase().trim();
        if (gName.contains('cashfree') && g.isActive) {
          return PaymentGatewayType.cashfree;
        }
        if (gName.contains('phonepe') && g.isActive) {
          return PaymentGatewayType.phonepe;
        }
      }
    }

    logger.i('[PaymentOrchestrator] Defaulting to PhonePe gateway');
    return PaymentGatewayType.phonepe;
  }

  /// Sets verification and error callbacks for the Cashfree SDK.
  /// Should be invoked during screen initialization.
  void initCashfreeCallbacks({
    required void Function(String orderId) onPaymentVerify,
    required void Function(CashfreePaymentResult result) onPaymentError,
  }) {
    CashfreePaymentService().setCallbacks(
      onPaymentVerify: onPaymentVerify,
      onPaymentError: onPaymentError,
    );
  }

  /// Opens the appropriate payment gateway checkout (PhonePe, Cashfree, etc.).
  ///
  /// - [gateway]: The gateway to open.
  /// - [orderCode]: The order UUID or transaction ID.
  /// - [paymentSessionId]: Cashfree session ID (if using Cashfree).
  /// - [token]: PhonePe checkout token (if using PhonePe).
  /// - [checkoutUrl]: Optional checkout/intent URL.
  /// - [base64Payload]: Optional PhonePe base64 payload.
  /// - [environmentStr]: Optional environment ('sandbox' or 'production').
  /// - [onStatusCheckRequired]: Invoked when SDK completes and status verification is needed.
  /// - [onError]: Invoked when immediate failure occurs before/during SDK launch.
  Future<void> openPaymentCheckout({
    required PaymentGatewayType gateway,
    required String orderCode,
    String? paymentSessionId,
    String? token,
    String? checkoutUrl,
    String? base64Payload,
    String? environmentStr,
    required void Function(String orderCode) onStatusCheckRequired,
    required void Function(String failureMessage) onError,
  }) async {
    logger.i(
      '[PaymentOrchestrator] Opening checkout via gateway: ${gateway.name}, orderCode: $orderCode',
    );

    switch (gateway) {
      case PaymentGatewayType.cashfree:
        final sessionId = paymentSessionId ?? '';
        if (sessionId.isEmpty) {
          const msg = 'Payment session ID is missing for Cashfree checkout.';
          logger.e('[PaymentOrchestrator] $msg');
          onError(msg);
          return;
        }

        final envStr = environmentStr?.toUpperCase().trim() ?? '';
        final cashfreeEnv =
            (envStr == 'PRODUCTION' || envStr == 'PROD')
                ? CashfreeEnvironment.production
                : CashfreeEnvironment.sandbox;

        final result = await CashfreePaymentService().doPayment(
          orderId: orderCode,
          paymentSessionId: sessionId,
          environment: cashfreeEnv,
        );

        if (!result.success) {
          final err = result.message ?? 'Failed to open Cashfree gateway.';
          logger.w('[PaymentOrchestrator] Cashfree launch failure: $err');
          onError(err);
        }
        break;

      case PaymentGatewayType.phonepe:
        try {
          final result = await PhonePePaymentService.instance.openCheckout(
            orderCode: orderCode,
            token: token,
            checkoutUrl: checkoutUrl,
            base64Payload: base64Payload,
          );

          if (!result.success && checkoutUrl == null && base64Payload == null) {
            final err = result.message ?? 'Failed to open PhonePe checkout.';
            logger.w('[PaymentOrchestrator] PhonePe launch error: $err');
            onError(err);
          }
        } catch (e) {
          logger.w('[PaymentOrchestrator] PhonePe checkout error: $e');
        } finally {
          onStatusCheckRequired(orderCode);
        }
        break;

      case PaymentGatewayType.razorpay:
      case PaymentGatewayType.stripe:
      case PaymentGatewayType.cod:
        logger.i('[PaymentOrchestrator] Gateway ${gateway.name} handled directly.');
        onStatusCheckRequired(orderCode);
        break;
    }
  }
}
