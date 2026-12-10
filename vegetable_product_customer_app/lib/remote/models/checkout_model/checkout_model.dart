class SlotModel {
  final String uuId;
  final String slotRange;
  final String startTime;
  final String endTime;
  final String deliveryDate;
  final bool isToday;
  final String label;

  SlotModel({
    required this.uuId,
    required this.slotRange,
    required this.startTime,
    required this.endTime,
    required this.deliveryDate,
    required this.isToday,
    required this.label,
  });

  /// Checks whether this slot has already passed for Today based on current local device time.
  bool isPassedToday([DateTime? now]) {
    if (!isToday) return false;
    final current = now ?? DateTime.now();

    final endMin = _parseTimeToMinutes(endTime);
    if (endMin == null) {
      final rangeParts = slotRange.split('-');
      if (rangeParts.length == 2) {
        final rangeEndMin = _parseTimeToMinutes(rangeParts[1].trim());
        if (rangeEndMin != null) {
          final currentMin = current.hour * 60 + current.minute;
          return currentMin >= rangeEndMin;
        }
      }
      return false;
    }

    final currentMin = current.hour * 60 + current.minute;
    return currentMin >= endMin;
  }

  /// Returns the formatted display label for the slot.
  /// If [isToday] is true but the slot time for today has already passed,
  /// it formats the label as "Tomorrow, <slotRange>".
  String displayLabel([DateTime? now]) {
    final rangeText = slotRange.isNotEmpty
        ? slotRange
        : (startTime.isNotEmpty && endTime.isNotEmpty
            ? '$startTime - $endTime'
            : (label.contains(',')
                ? label.split(',').sublist(1).join(',').trim()
                : label));

    if (isPassedToday(now)) {
      return 'Tomorrow, $rangeText';
    }

    if (label.isNotEmpty &&
        (label.startsWith('Today') || label.startsWith('Tomorrow'))) {
      return label;
    }

    final prefix = isToday ? 'Today' : 'Tomorrow';
    return '$prefix, $rangeText';
  }

  static int? _parseTimeToMinutes(String timeStr) {
    if (timeStr.trim().isEmpty) return null;
    try {
      final clean = timeStr.trim().toUpperCase();
      final isPm = clean.contains('PM');
      final isAm = clean.contains('AM');

      final digitsOnly = clean.replaceAll(RegExp(r'[^\d:]'), '').trim();
      final parts = digitsOnly.split(':');
      if (parts.isEmpty) return null;

      int hour = int.parse(parts[0]);
      int minute = parts.length > 1 ? int.parse(parts[1]) : 0;

      if (isPm && hour < 12) {
        hour += 12;
      } else if (isAm && hour == 12) {
        hour = 0;
      }

      return hour * 60 + minute;
    } catch (_) {
      return null;
    }
  }

  factory SlotModel.fromJson(Map<String, dynamic> json) {
    return SlotModel(
      uuId: json['uu_id'] ?? '',
      slotRange: json['slot_range'] ?? '',
      startTime: json['start_time'] ?? '',
      endTime: json['end_time'] ?? '',
      deliveryDate: json['delivery_date'] ?? '',
      isToday: json['is_today'] ?? false,
      label: json['label'] ?? '',
    );
  }
}

class PaymentGatewayModel {
  final int id;
  final String gatewayName;
  final String displayTitle;
  final String apiKey;
  final String environment;
  final String currency;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  const PaymentGatewayModel({
    this.id = 0,
    this.gatewayName = '',
    this.displayTitle = '',
    this.apiKey = '',
    this.environment = '',
    this.currency = 'INR',
    this.isActive = false,
    this.createdAt = '',
    this.updatedAt = '',
  });

  factory PaymentGatewayModel.fromJson(Map<String, dynamic> json) {
    return PaymentGatewayModel(
      id: json['id'] ?? 0,
      gatewayName: json['gateway_name']?.toString() ?? '',
      displayTitle: json['display_title']?.toString() ?? '',
      apiKey: json['api_key']?.toString() ?? '',
      environment: json['environment']?.toString() ?? '',
      currency: json['currency']?.toString() ?? 'INR',
      isActive: json['is_active'] ?? false,
      createdAt: json['created_at']?.toString() ?? '',
      updatedAt: json['updated_at']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'gateway_name': gatewayName,
    'display_title': displayTitle,
    'api_key': apiKey,
    'environment': environment,
    'currency': currency,
    'is_active': isActive,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };
}

class OrderSettingsModel {
  final int id;
  final String uuId;
  final bool isCodEnabled;
  final bool isOnlineEnabled;
  final bool isFirstOrderFree;
  final String? autoAssignMode;
  final String? mode;
  final bool isActive;
  final String createdAt;
  final List<PaymentGatewayModel> paymentGateways;

  OrderSettingsModel({
    required this.id,
    required this.uuId,
    required this.isCodEnabled,
    required this.isOnlineEnabled,
    required this.isFirstOrderFree,
    this.autoAssignMode,
    this.mode,
    required this.isActive,
    required this.createdAt,
    this.paymentGateways = const [],
  });

  bool get isSlotWise {
    final m = (mode ?? autoAssignMode ?? '').trim().toLowerCase();
    return m.contains('slot');
  }

  bool get isAutoAssign {
    final m = (mode ?? autoAssignMode ?? '').trim().toLowerCase();
    if (m.contains('auto')) return true;
    if (m.contains('slot')) return false;
    return false;
  }

  PaymentGatewayModel? get activeGateway {
    for (final gateway in paymentGateways) {
      if (gateway.isActive) return gateway;
    }
    return null;
  }

  String get activeGatewayName =>
      activeGateway?.gatewayName.toLowerCase().trim() ?? '';

  factory OrderSettingsModel.fromJson(Map<String, dynamic> json) {
    final gatewaysRaw = json['payment_gateways'];
    List<PaymentGatewayModel> parsedGateways = [];
    if (gatewaysRaw is List) {
      parsedGateways = gatewaysRaw
          .whereType<Map<String, dynamic>>()
          .map((g) => PaymentGatewayModel.fromJson(g))
          .toList();
    }

    final rawMode = json['mode']?.toString() ??
        json['auto_assign_mode']?.toString() ??
        json['auto_assign']?.toString() ??
        json['autoAssignMode']?.toString() ??
        json['delivery_mode']?.toString() ??
        json['order_mode']?.toString();

    return OrderSettingsModel(
      id: json['id'] ?? 0,
      uuId: json['uu_id'] ?? '',
      isCodEnabled: json['is_cod_enabled'] ?? false,
      isOnlineEnabled: json['is_online_enabled'] ?? false,
      isFirstOrderFree: json['is_first_order_free'] ?? false,
      autoAssignMode: rawMode,
      mode: rawMode,
      isActive: json['is_active'] ?? false,
      createdAt: json['created_at'] ?? '',
      paymentGateways: parsedGateways,
    );
  }
}

class CheckoutParamsModel {
  final String? redirectUrl;
  final String? merchantId;
  final String? merchantTransactionId;
  final String? environment;
  final String? mode;

  CheckoutParamsModel({
    this.redirectUrl,
    this.merchantId,
    this.merchantTransactionId,
    this.environment,
    this.mode,
  });

  factory CheckoutParamsModel.fromJson(Map<String, dynamic> json) {
    return CheckoutParamsModel(
      redirectUrl: (json['redirect_url'] ?? json['redirectUrl'])?.toString(),
      merchantId: (json['merchant_id'] ?? json['merchantId'])?.toString(),
      merchantTransactionId:
          (json['merchant_transaction_id'] ?? json['merchantTransactionId'])
              ?.toString(),
      environment: json['environment']?.toString(),
      mode: json['mode']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        if (redirectUrl != null) 'redirect_url': redirectUrl,
        if (merchantId != null) 'merchant_id': merchantId,
        if (merchantTransactionId != null)
          'merchant_transaction_id': merchantTransactionId,
        if (environment != null) 'environment': environment,
        if (mode != null) 'mode': mode,
      };
}

class PaymentSessionModel {
  final String? gateway;
  final String? orderId;
  final String? gatewayOrderId;
  final double? amount;
  final String? currency;
  final CheckoutParamsModel? checkoutParams;

  PaymentSessionModel({
    this.gateway,
    this.orderId,
    this.gatewayOrderId,
    this.amount,
    this.currency,
    this.checkoutParams,
  });

  factory PaymentSessionModel.fromJson(Map<String, dynamic> json) {
    return PaymentSessionModel(
      gateway: json['gateway']?.toString(),
      orderId: (json['order_id'] ?? json['orderId'])?.toString(),
      gatewayOrderId:
          (json['gateway_order_id'] ?? json['gatewayOrderId'])?.toString(),
      amount: (json['amount'] as num?)?.toDouble(),
      currency: json['currency']?.toString(),
      checkoutParams: json['checkout_params'] != null &&
              json['checkout_params'] is Map<String, dynamic>
          ? CheckoutParamsModel.fromJson(
              json['checkout_params'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        if (gateway != null) 'gateway': gateway,
        if (orderId != null) 'order_id': orderId,
        if (gatewayOrderId != null) 'gateway_order_id': gatewayOrderId,
        if (amount != null) 'amount': amount,
        if (currency != null) 'currency': currency,
        if (checkoutParams != null) 'checkout_params': checkoutParams!.toJson(),
      };
}

class PlaceOrderResponseModel {
  final int id;
  final String uuId;
  final double totalAmount;
  final double discountedTotal;
  final double deliveryCharge;
  final double grandTotal;
  final String? customerNote;
  final String? paymentMode;
  final String? paymentStatus;
  final String? paymentGateway;
  final String? txnId;
  final String? txnDate;
  final PaymentSessionModel? paymentSession;

  PlaceOrderResponseModel({
    required this.id,
    required this.uuId,
    required this.totalAmount,
    required this.discountedTotal,
    required this.deliveryCharge,
    required this.grandTotal,
    this.customerNote,
    this.paymentMode,
    this.paymentStatus,
    this.paymentGateway,
    this.txnId,
    this.txnDate,
    this.paymentSession,
  });

  factory PlaceOrderResponseModel.fromJson(Map<String, dynamic> json) {
    return PlaceOrderResponseModel(
      id: json['id'] ?? 0,
      uuId: json['uu_id'] ?? json['uuid'] ?? '',
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0.0,
      discountedTotal: (json['discounted_total'] as num?)?.toDouble() ?? 0.0,
      deliveryCharge: (json['delivery_charge'] as num?)?.toDouble() ?? 0.0,
      grandTotal: (json['grand_total'] as num?)?.toDouble() ?? 0.0,
      customerNote: json['customer_note'] as String?,
      paymentMode: (json['payment_mode'] ?? json['paymentMode'])?.toString(),
      paymentStatus:
          (json['payment_status'] ?? json['paymentStatus'])?.toString(),
      paymentGateway:
          (json['payment_gateway'] ?? json['paymentGateway'])?.toString(),
      txnId: (json['txnid'] ?? json['txn_id'])?.toString(),
      txnDate: (json['txndate'] ?? json['txn_date'])?.toString(),
      paymentSession: json['payment_session'] != null &&
              json['payment_session'] is Map<String, dynamic>
          ? PaymentSessionModel.fromJson(
              json['payment_session'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}

class FoodCalculateTotalsDataModel {
  final String customerUuid;
  final String addressUuid;
  final double subtotal;
  final double tax;
  final double deliveryCharge;
  final double packingCharge;
  final double platformCharges;
  final double couponDiscount;
  final int walletPointsUsed;
  final double walletDiscountAmount;
  final double discountedTotal;
  final double grandTotal;

  FoodCalculateTotalsDataModel({
    required this.customerUuid,
    required this.addressUuid,
    required this.subtotal,
    required this.tax,
    required this.deliveryCharge,
    required this.packingCharge,
    required this.platformCharges,
    required this.couponDiscount,
    required this.walletPointsUsed,
    required this.walletDiscountAmount,
    required this.discountedTotal,
    required this.grandTotal,
  });

  factory FoodCalculateTotalsDataModel.fromJson(Map<String, dynamic> json) {
    return FoodCalculateTotalsDataModel(
      customerUuid: json['customer_uu_id']?.toString() ?? '',
      addressUuid: json['address_uu_id']?.toString() ?? '',
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      tax: (json['tax'] as num?)?.toDouble() ?? 0.0,
      deliveryCharge: (json['delivery_charge'] as num?)?.toDouble() ?? 0.0,
      packingCharge: (json['packing_charge'] as num?)?.toDouble() ?? 0.0,
      platformCharges: (json['platform_charges'] as num?)?.toDouble() ?? 0.0,
      couponDiscount: (json['coupon_discount'] as num?)?.toDouble() ?? 0.0,
      walletPointsUsed: (json['wallet_points_used'] as num?)?.toInt() ?? 0,
      walletDiscountAmount: (json['wallet_discount_amount'] as num?)?.toDouble() ?? 0.0,
      discountedTotal: (json['discounted_total'] as num?)?.toDouble() ?? 0.0,
      grandTotal: (json['grand_total'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'customer_uu_id': customerUuid,
        'address_uu_id': addressUuid,
        'subtotal': subtotal,
        'tax': tax,
        'delivery_charge': deliveryCharge,
        'packing_charge': packingCharge,
        'platform_charges': platformCharges,
        'coupon_discount': couponDiscount,
        'wallet_points_used': walletPointsUsed,
        'wallet_discount_amount': walletDiscountAmount,
        'discounted_total': discountedTotal,
        'grand_total': grandTotal,
      };
}

class FoodCalculateTotalsResponseModel {
  final int status;
  final String message;
  final FoodCalculateTotalsDataModel? data;

  FoodCalculateTotalsResponseModel({
    required this.status,
    required this.message,
    this.data,
  });

  factory FoodCalculateTotalsResponseModel.fromJson(Map<String, dynamic> json) {
    return FoodCalculateTotalsResponseModel(
      status: (json['status'] as num?)?.toInt() ?? 200,
      message: json['message']?.toString() ?? '',
      data: json['data'] != null && json['data'] is Map<String, dynamic>
          ? FoodCalculateTotalsDataModel.fromJson(json['data'] as Map<String, dynamic>)
          : null,
    );
  }
}
