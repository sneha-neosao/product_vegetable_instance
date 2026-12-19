import 'dart:convert';

import 'package:equatable/equatable.dart';

/// Response model for Wallet Summary API:
/// GET /api/v1/web/summary
///
/// Example:
/// {
///   "status": 200,
///   "message": "Wallet summary fetched successfully",
///   "data": {
///     "wallet_balance_points": 0,
///     "wallet_balance_rupees": 0,
///     "total_earned_points": 0,
///     "total_used_points": 0
///   }
/// }
class WalletSummaryResponse extends Equatable {
  final int status;
  final String message;
  final WalletSummaryData? data;

  const WalletSummaryResponse({this.status = 0, this.message = '', this.data});

  factory WalletSummaryResponse.fromRawJson(String str) =>
      WalletSummaryResponse.fromJson(json.decode(str) as Map<String, dynamic>?);

  String toRawJson() => json.encode(toJson());

  factory WalletSummaryResponse.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const WalletSummaryResponse();
    return WalletSummaryResponse(
      status: (json['status'] as num?)?.toInt() ?? 0,
      message: json['message']?.toString() ?? '',
      data: json['data'] != null && json['data'] is Map<String, dynamic>
          ? WalletSummaryData.fromJson(json['data'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'status': status,
    'message': message,
    'data': data?.toJson(),
  };

  @override
  List<Object?> get props => [status, message, data];
}

class WalletSummaryData extends Equatable {
  final num walletBalancePoints;
  final num walletBalanceRupees;
  final num totalEarnedPoints;
  final num totalUsedPoints;
  final WalletSettingsData? walletSettings;

  const WalletSummaryData({
    this.walletBalancePoints = 0,
    this.walletBalanceRupees = 0,
    this.totalEarnedPoints = 0,
    this.totalUsedPoints = 0,
    this.walletSettings,
  });

  factory WalletSummaryData.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const WalletSummaryData();
    final walletSettingsJson = json['wallet_settings'];
    return WalletSummaryData(
      walletBalancePoints: (json['wallet_balance_points'] as num?) ?? 0,
      walletBalanceRupees: (json['wallet_balance_rupees'] as num?) ?? 0,
      totalEarnedPoints: (json['total_earned_points'] as num?) ?? 0,
      totalUsedPoints: (json['total_used_points'] as num?) ?? 0,
      walletSettings: walletSettingsJson is Map<String, dynamic>
          ? WalletSettingsData.fromJson(walletSettingsJson)
          : walletSettingsJson is Map
          ? WalletSettingsData.fromJson(
              Map<String, dynamic>.from(walletSettingsJson),
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'wallet_balance_points': walletBalancePoints,
    'wallet_balance_rupees': walletBalanceRupees,
    'total_earned_points': totalEarnedPoints,
    'total_used_points': totalUsedPoints,
    'wallet_settings': walletSettings?.toJson(),
  };

  @override
  List<Object?> get props => [
    walletBalancePoints,
    walletBalanceRupees,
    totalEarnedPoints,
    totalUsedPoints,
    walletSettings,
  ];
}

class WalletSettingsData extends Equatable {
  final bool isEnabled;
  final num perPointAmount;
  final num maxUsagePercent;

  const WalletSettingsData({
    this.isEnabled = false,
    this.perPointAmount = 1,
    this.maxUsagePercent = 100,
  });

  factory WalletSettingsData.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const WalletSettingsData();
    return WalletSettingsData(
      isEnabled: json['is_enabled'] is bool
          ? json['is_enabled'] as bool
          : json['is_enabled']?.toString() == 'true',
      perPointAmount: (json['per_point_amount'] as num?) ?? 1,
      maxUsagePercent: (json['max_usage_percent'] as num?) ?? 100,
    );
  }

  Map<String, dynamic> toJson() => {
    'is_enabled': isEnabled,
    'per_point_amount': perPointAmount,
    'max_usage_percent': maxUsagePercent,
  };

  @override
  List<Object?> get props => [isEnabled, perPointAmount, maxUsagePercent];
}
