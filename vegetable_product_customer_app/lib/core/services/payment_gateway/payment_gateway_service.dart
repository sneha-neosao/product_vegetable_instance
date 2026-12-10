import 'cashfree_service.dart';
import 'phonepe_service.dart';
import 'payment_result.dart';
import '../../utils/logger.dart';

/// Unified Payment Gateway Service managing both PhonePe and Cashfree integrations.
class PaymentGatewayService {
  final PhonePeService phonePeService;
  final CashfreeService cashfreeService;

  PaymentGatewayService({
    PhonePeService? phonePeService,
    CashfreeService? cashfreeService,
  })  : phonePeService = phonePeService ?? PhonePeService(),
        cashfreeService = cashfreeService ?? CashfreeService();

  /// Initializes required gateways (e.g., PhonePe SDK).
  Future<void> initializeGateways({
    PhonePeConfig? phonePeConfig,
    CashfreeConfig? cashfreeConfig,
  }) async {
    try {
      logger.i('💳 Initializing Payment Gateways (PhonePe & Cashfree)...');
      await phonePeService.init(config: phonePeConfig);
      if (cashfreeConfig != null) {
        cashfreeService.updateConfig(cashfreeConfig);
      }
      logger.i('💳 Payment Gateways initialized successfully');
    } catch (e, stackTrace) {
      logger.e('❌ Failed to initialize payment gateways: $e', stackTrace: stackTrace);
    }
  }

  /// Initiates payment on the selected gateway.
  ///
  /// For PhonePe: pass [phonePeBase64Payload] (or pass [amountInRupees] and [customerUserId]).
  /// For Cashfree: pass [orderId] and [cashfreePaymentSessionId].
  Future<PaymentResult> pay({
    required PaymentGatewayType gateway,
    String? orderId,
    double? amountInRupees,
    // PhonePe parameters
    String? phonePeBase64Payload,
    String? phonePeAppSchema,
    String? customerUserId,
    String? customerPhone,
    // Cashfree parameters
    String? cashfreePaymentSessionId,
    String? themeColorHex,
  }) async {
    switch (gateway) {
      case PaymentGatewayType.phonepe:
        if (phonePeBase64Payload != null) {
          return await phonePeService.startTransactionWithPayload(
            base64Payload: phonePeBase64Payload,
            appSchema: phonePeAppSchema,
            orderId: orderId,
          );
        } else if (amountInRupees != null && customerUserId != null) {
          final txId = orderId ?? 'TXN_${DateTime.now().millisecondsSinceEpoch}';
          return await phonePeService.startTestTransaction(
            amountInRupees: amountInRupees,
            transactionId: txId,
            userId: customerUserId,
            mobileNumber: customerPhone ?? '',
            orderId: orderId,
          );
        } else {
          return PaymentResult.failed(
            gateway: PaymentGatewayType.phonepe,
            orderId: orderId,
            message: 'PhonePe requires either base64Payload or amount+customerUserId',
          );
        }

      case PaymentGatewayType.cashfree:
        if (orderId == null || cashfreePaymentSessionId == null) {
          return PaymentResult.failed(
            gateway: PaymentGatewayType.cashfree,
            orderId: orderId,
            message: 'Cashfree requires both orderId and cashfreePaymentSessionId',
          );
        }
        return await cashfreeService.startPayment(
          orderId: orderId,
          paymentSessionId: cashfreePaymentSessionId,
          themeColorHex: themeColorHex,
        );

      case PaymentGatewayType.razorpay:
      case PaymentGatewayType.stripe:
        return PaymentResult.failed(
          gateway: gateway,
          orderId: orderId,
          message: '${gateway.name.toUpperCase()} integration is configured via PaymentOrchestratorService',
        );

      case PaymentGatewayType.cod:
        return PaymentResult.success(
          gateway: PaymentGatewayType.cod,
          orderId: orderId,
          message: 'Cash on delivery selected',
        );
    }
  }
}
