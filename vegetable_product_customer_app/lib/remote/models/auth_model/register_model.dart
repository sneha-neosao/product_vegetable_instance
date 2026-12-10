import 'dart:convert';

RegisterModel registerModelFromJson(String str) =>
    RegisterModel.fromJson(json.decode(str));

String registerModelToJson(RegisterModel data) => json.encode(data.toJson());

class RegisterModel {
  int status;
  String message;
  RegisterData? data;

  RegisterModel({required this.status, required this.message, this.data});

  factory RegisterModel.fromJson(Map<String, dynamic> json) => RegisterModel(
    status: json["status"] ?? 0,
    message: json["message"] ?? "Unknown error",
    data: json["data"] != null ? RegisterData.fromJson(json["data"]) : null,
  );

  Map<String, dynamic> toJson() => {
    "status": status,
    "message": message,
    "data": data?.toJson(),
  };
}

typedef Data = RegisterData;

class RegisterData {
  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final RegisterCustomer? customer;
  final bool cartMerged;
  final String? mobile;

  RegisterData({
    this.accessToken = '',
    this.refreshToken = '',
    this.tokenType = '',
    this.customer,
    this.cartMerged = false,
    this.mobile,
  });

  factory RegisterData.fromJson(Map<String, dynamic> json) => RegisterData(
    accessToken: json["access_token"] ?? "",
    refreshToken: json["refresh_token"] ?? "",
    tokenType: json["token_type"] ?? "",
    customer: json["customer"] != null ? RegisterCustomer.fromJson(json["customer"]) : null,
    cartMerged: json["cart_merged"] ?? false,
    mobile: json["mobile"]?.toString(),
  );

  Map<String, dynamic> toJson() => {
    "access_token": accessToken,
    "refresh_token": refreshToken,
    "token_type": tokenType,
    "customer": customer?.toJson(),
    "cart_merged": cartMerged,
    if (mobile != null) "mobile": mobile,
  };
}

class RegisterCustomer {
  final int id;
  final String uuId;
  final String name;
  final String email;
  final String contact;
  final String? alternateNumber;
  final bool isActive;

  RegisterCustomer({
    required this.id,
    required this.uuId,
    required this.name,
    required this.email,
    required this.contact,
    this.alternateNumber,
    required this.isActive,
  });

  factory RegisterCustomer.fromJson(Map<String, dynamic> json) => RegisterCustomer(
    id: json["id"] ?? 0,
    uuId: json["uu_id"] ?? "",
    name: json["name"] ?? "",
    email: json["email"] ?? "",
    contact: json["contact"] ?? "",
    alternateNumber: json["alternate_number"]?.toString(),
    isActive: json["is_active"] ?? false,
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "uu_id": uuId,
    "name": name,
    "email": email,
    "contact": contact,
    "alternate_number": alternateNumber,
    "is_active": isActive,
  };
}
