import 'dart:convert';
import 'package:equatable/equatable.dart';

AuthVerifyModel authVerifyModelFromJson(String str) =>
    AuthVerifyModel.fromJson(json.decode(str) as Map<String, dynamic>);

String authVerifyModelToJson(AuthVerifyModel data) =>
    json.encode(data.toJson());

class AuthVerifyUser extends Equatable {
  final int? id;
  final String? uuId;
  final String? name;
  final String? email;
  final String? contact;
  final bool? isActive;

  const AuthVerifyUser({
    this.id,
    this.uuId,
    this.name,
    this.email,
    this.contact,
    this.isActive,
  });

  factory AuthVerifyUser.fromJson(Map<String, dynamic> json) {
    return AuthVerifyUser(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? ''),
      uuId: (json['uu_id'] ?? json['uuid'])?.toString(),
      name: json['name']?.toString(),
      email: json['email']?.toString(),
      contact: (json['contact'] ?? json['phone_number'])?.toString(),
      isActive: json['is_active'] is bool
          ? json['is_active'] as bool
          : (json['is_active'] == 1 || json['is_active']?.toString() == 'true'),
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        if (uuId != null) 'uu_id': uuId,
        if (name != null) 'name': name,
        if (email != null) 'email': email,
        if (contact != null) 'contact': contact,
        if (isActive != null) 'is_active': isActive,
      };

  @override
  List<Object?> get props => [id, uuId, name, email, contact, isActive];
}

class AuthVerifyModel extends Equatable {
  final bool isNewUser;
  final String? accessToken;
  final AuthVerifyUser? user;
  final String? registrationToken;
  final String? phoneNumber;
  final int? status;
  final String? message;

  const AuthVerifyModel({
    required this.isNewUser,
    this.accessToken,
    this.user,
    this.registrationToken,
    this.phoneNumber,
    this.status,
    this.message,
  });

  factory AuthVerifyModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    final rawIsNewUser = data['is_new_user'] ?? json['is_new_user'];
    final bool isNew = rawIsNewUser is bool
        ? rawIsNewUser
        : (rawIsNewUser == true ||
            rawIsNewUser?.toString() == 'true' ||
            rawIsNewUser == 1);

    return AuthVerifyModel(
      isNewUser: isNew,
      accessToken: (data['access_token'] ?? json['access_token'])?.toString(),
      user: (data['user'] ?? json['user']) is Map<String, dynamic>
          ? AuthVerifyUser.fromJson(
              (data['user'] ?? json['user']) as Map<String, dynamic>,
            )
          : null,
      registrationToken:
          (data['registration_token'] ?? json['registration_token'])
              ?.toString(),
      phoneNumber:
          (data['phone_number'] ?? data['contact'] ?? json['phone_number'])
              ?.toString(),
      status: json['status'] is int
          ? json['status'] as int
          : int.tryParse(json['status']?.toString() ?? ''),
      message: json['message']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'is_new_user': isNewUser,
        if (accessToken != null) 'access_token': accessToken,
        if (user != null) 'user': user!.toJson(),
        if (registrationToken != null) 'registration_token': registrationToken,
        if (phoneNumber != null) 'phone_number': phoneNumber,
        if (status != null) 'status': status,
        if (message != null) 'message': message,
      };

  @override
  List<Object?> get props => [
        isNewUser,
        accessToken,
        user,
        registrationToken,
        phoneNumber,
        status,
        message,
      ];
}
