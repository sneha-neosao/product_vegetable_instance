import 'package:equatable/equatable.dart';

/// Represents the status of a payment transaction.
enum PaymentStatus {
  success,
  failed,
  cancelled,
  pending,
}

/// The payment gateway provider used for the transaction.
enum PaymentGatewayType {
  phonepe,
  cashfree,
  razorpay,
  stripe,
  cod,
}

/// Encapsulates the response from any payment gateway.
class PaymentResult extends Equatable {
  final PaymentStatus status;
  final PaymentGatewayType gateway;
  final String? orderId;
  final String? transactionId;
  final String? message;
  final Map<String, dynamic>? rawResponse;

  const PaymentResult({
    required this.status,
    required this.gateway,
    this.orderId,
    this.transactionId,
    this.message,
    this.rawResponse,
  });

  bool get isSuccess => status == PaymentStatus.success;
  bool get isFailed => status == PaymentStatus.failed;
  bool get isCancelled => status == PaymentStatus.cancelled;
  bool get isPending => status == PaymentStatus.pending;

  factory PaymentResult.success({
    required PaymentGatewayType gateway,
    String? orderId,
    String? transactionId,
    String? message,
    Map<String, dynamic>? rawResponse,
  }) {
    return PaymentResult(
      status: PaymentStatus.success,
      gateway: gateway,
      orderId: orderId,
      transactionId: transactionId,
      message: message ?? 'Payment completed successfully',
      rawResponse: rawResponse,
    );
  }

  factory PaymentResult.failed({
    required PaymentGatewayType gateway,
    String? orderId,
    String? transactionId,
    String? message,
    Map<String, dynamic>? rawResponse,
  }) {
    return PaymentResult(
      status: PaymentStatus.failed,
      gateway: gateway,
      orderId: orderId,
      transactionId: transactionId,
      message: message ?? 'Payment failed',
      rawResponse: rawResponse,
    );
  }

  factory PaymentResult.cancelled({
    required PaymentGatewayType gateway,
    String? orderId,
    String? transactionId,
    String? message,
    Map<String, dynamic>? rawResponse,
  }) {
    return PaymentResult(
      status: PaymentStatus.cancelled,
      gateway: gateway,
      orderId: orderId,
      transactionId: transactionId,
      message: message ?? 'Payment was cancelled by the user',
      rawResponse: rawResponse,
    );
  }

  factory PaymentResult.pending({
    required PaymentGatewayType gateway,
    String? orderId,
    String? transactionId,
    String? message,
    Map<String, dynamic>? rawResponse,
  }) {
    return PaymentResult(
      status: PaymentStatus.pending,
      gateway: gateway,
      orderId: orderId,
      transactionId: transactionId,
      message: message ?? 'Payment is pending confirmation',
      rawResponse: rawResponse,
    );
  }

  @override
  List<Object?> get props => [
        status,
        gateway,
        orderId,
        transactionId,
        message,
        rawResponse,
      ];
}
