import 'dart:convert';
import 'package:equatable/equatable.dart';

AuthInitiateModel authInitiateModelFromJson(String str) =>
    AuthInitiateModel.fromJson(json.decode(str) as Map<String, dynamic>);

String authInitiateModelToJson(AuthInitiateModel data) =>
    json.encode(data.toJson());

class AuthInitiateModel extends Equatable {
  final String flow;
  final String provider;
  final int? status;
  final String? message;

  const AuthInitiateModel({
    required this.flow,
    required this.provider,
    this.status,
    this.message,
  });

  factory AuthInitiateModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    return AuthInitiateModel(
      flow: (data['flow'] ?? json['flow'] ?? '').toString(),
      provider: (data['provider'] ?? json['provider'] ?? '').toString(),
      status: json['status'] is int
          ? json['status'] as int
          : int.tryParse(json['status']?.toString() ?? ''),
      message: json['message']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'flow': flow,
        'provider': provider,
        if (status != null) 'status': status,
        if (message != null) 'message': message,
      };

  @override
  List<Object?> get props => [flow, provider, status, message];
}

