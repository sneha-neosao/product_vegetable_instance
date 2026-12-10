class WalletSettings {
  final bool isEnabled;
  final double perPointAmount;
  final double maxUsagePercent;

  const WalletSettings({
    required this.isEnabled,
    required this.perPointAmount,
    required this.maxUsagePercent,
  });

  factory WalletSettings.fromJson(Map<String, dynamic> json) {
    double? _toDouble(dynamic val) {
      if (val == null) return null;
      if (val is num) return val.toDouble();
      if (val is String && val.isNotEmpty) return double.tryParse(val);
      return null;
    }
    return WalletSettings(
      isEnabled: json["is_enabled"] is bool
          ? json["is_enabled"]
          : (json["is_enabled"]?.toString() == 'true' || json["is_enabled"] == 1),
      perPointAmount: _toDouble(json["per_point_amount"]) ?? 1.0,
      maxUsagePercent: _toDouble(json["max_usage_percent"]) ?? 100.0,
    );
  }

  Map<String, dynamic> toJson() => {
        "is_enabled": isEnabled,
        "per_point_amount": perPointAmount,
        "max_usage_percent": maxUsagePercent,
      };
}

class WalletSummary {
  final int walletBalancePoints;
  final double walletBalanceRupees;
  final double walletUsageLimitPercent;
  final int totalEarnedPoints;
  final int totalUsedPoints;
  final WalletSettings? walletSettings;

  const WalletSummary({
    required this.walletBalancePoints,
    required this.walletBalanceRupees,
    this.walletUsageLimitPercent = 100.0,
    this.totalEarnedPoints = 0,
    this.totalUsedPoints = 0,
    this.walletSettings,
  });

  factory WalletSummary.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? {};
    final walletSettingsMap = data['wallet_settings'];
    WalletSettings? settings;
    if (walletSettingsMap is Map<String, dynamic>) {
      settings = WalletSettings.fromJson(walletSettingsMap);
    } else if (walletSettingsMap is Map) {
      settings = WalletSettings.fromJson(Map<String, dynamic>.from(walletSettingsMap));
    }

    final double limitPct = settings?.maxUsagePercent ??
        (data['wallet_usage_limit_percent'] as num?)?.toDouble() ??
        100.0;

    return WalletSummary(
      walletBalancePoints: (data['wallet_balance_points'] as num?)?.toInt() ?? 0,
      walletBalanceRupees: (data['wallet_balance_rupees'] as num?)?.toDouble() ?? 0.0,
      walletUsageLimitPercent: limitPct,
      totalEarnedPoints: (data['total_earned_points'] as num?)?.toInt() ?? 0,
      totalUsedPoints: (data['total_used_points'] as num?)?.toInt() ?? 0,
      walletSettings: settings,
    );
  }
}

class WalletTransaction {
  final int id;
  final int? orderId;
  final String? orderUuId;
  final double? orderTotalAmount;
  final double? walletDiscountAmount;
  final double? discountedTotal;
  final String transactionType;
  final int points;
  final double rupees;
  final String description;
  final String createdAt;

  WalletTransaction({
    required this.id,
    this.orderId,
    this.orderUuId,
    this.orderTotalAmount,
    this.walletDiscountAmount,
    this.discountedTotal,
    required this.transactionType,
    required this.points,
    required this.rupees,
    required this.description,
    required this.createdAt,
  });

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    return WalletTransaction(
      id: json['id'] ?? 0,
      orderId: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      orderUuId: json['order_uu_id'],
      orderTotalAmount: (json['order_total_amount'] as num?)?.toDouble(),
      walletDiscountAmount: (json['wallet_discount_amount'] as num?)?.toDouble(),
      discountedTotal: (json['discounted_total'] as num?)?.toDouble(),
      transactionType: json['transaction_type'] ?? 'CREDIT',
      points: (json['points'] as num?)?.toInt() ?? 0,
      rupees: (json['rupees'] as num?)?.toDouble() ?? 0.0,
      description: json['description'] ?? '',
      createdAt: json['created_at'] ?? '',
    );
  }
}

class WalletTransactionsResponse {
  final List<WalletTransaction> transactions;
  final Pagination? pagination;

  WalletTransactionsResponse({
    required this.transactions,
    this.pagination,
  });

  factory WalletTransactionsResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as List? ?? [];
    return WalletTransactionsResponse(
      transactions: data.map((e) => WalletTransaction.fromJson(e)).toList(),
      pagination: json['pagination'] != null ? Pagination.fromJson(json['pagination']) : null,
    );
  }
}

class Pagination {
  final int total;
  final int perPage;
  final int currentPage;
  final int totalPages;

  Pagination({
    required this.total,
    required this.perPage,
    required this.currentPage,
    required this.totalPages,
  });

  factory Pagination.fromJson(Map<String, dynamic> json) {
    return Pagination(
      total: json['total'] ?? 0,
      perPage: json['per_page'] ?? 10,
      currentPage: json['current_page'] ?? 1,
      totalPages: json['total_pages'] ?? 1,
    );
  }
}

class WalletApplyResponse {
  final int points;
  final double rupees;
  final String message;

  WalletApplyResponse({
    required this.points,
    required this.rupees,
    required this.message,
  });

  factory WalletApplyResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? {};
    return WalletApplyResponse(
      points: (data['points'] as num?)?.toInt() ?? 0,
      rupees: (data['rupees'] as num?)?.toDouble() ?? 0.0,
      message: json['message'] ?? '',
    );
  }
}

class WalletRemoveResponse {
  final bool removed;
  final String message;

  WalletRemoveResponse({
    required this.removed,
    required this.message,
  });

  factory WalletRemoveResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? {};
    return WalletRemoveResponse(
      removed: data['removed'] ?? false,
      message: json['message'] ?? '',
    );
  }
}
