import 'dart:convert';

VerifyOtpModel sendOtpVerifyModelFromJson(String str) =>
    VerifyOtpModel.fromJson(json.decode(str));

String sendOtpVerifyModelToJson(VerifyOtpModel data) =>
    json.encode(data.toJson());

class VerifyOtpModel {
  int status;
  String message;
  Data? data;

  VerifyOtpModel({required this.status, required this.message, this.data});

  factory VerifyOtpModel.fromJson(Map<String, dynamic> json) => VerifyOtpModel(
    status: json["status"] ?? 0,
    message: json["message"] ?? "Unknown error",
    data: json["data"] != null ? Data.fromJson(json["data"]) : null,
  );

  Map<String, dynamic> toJson() => {
    "status": status,
    "message": message,
    "data": data?.toJson(),
  };
}

class Data {
  bool? isExist;
  bool? isNewUser;
  bool? isVerified;
  bool? isActive;
  bool? isBlock;
  String? mobile;
  String? accessToken;
  String? refreshToken;
  String? tokenType;
  Customer? customer;
  bool cartMerged;

  Data({
    this.isExist,
    this.isNewUser,
    this.isVerified,
    this.isActive,
    this.isBlock,
    this.mobile,
    this.accessToken,
    this.refreshToken,
    this.tokenType,
    this.customer,
    this.cartMerged = false,
  });

  factory Data.fromJson(Map<String, dynamic> json) => Data(
    isExist: json["is_exist"] as bool?,
    isNewUser: json["is_new_user"] as bool?,
    isVerified: json["is_verified"] as bool?,
    isActive: json["is_active"] as bool?,
    isBlock: json["is_block"] as bool?,
    mobile: json["mobile"]?.toString(),
    accessToken: json["access_token"] as String?,
    refreshToken: json["refresh_token"] as String?,
    tokenType: json["token_type"] as String?,
    customer: json["customer"] != null && json["customer"] is Map<String, dynamic>
        ? Customer.fromJson(json["customer"] as Map<String, dynamic>)
        : null,
    cartMerged: json["cart_merged"] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    "is_exist": isExist,
    "is_new_user": isNewUser,
    "is_verified": isVerified,
    "is_active": isActive,
    "is_block": isBlock,
    "mobile": mobile,
    "access_token": accessToken,
    "refresh_token": refreshToken,
    "token_type": tokenType,
    "customer": customer?.toJson(),
    "cart_merged": cartMerged,
  };
}

class Customer {
  int id;
  String uuId;
  String name;
  String contact;
  String email;
  String? alternateNumber;
  bool isActive;

  Customer({
    required this.id,
    required this.uuId,
    required this.name,
    required this.contact,
    required this.email,
    this.alternateNumber,
    required this.isActive,
  });

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
    id: json["id"] ?? 0,
    uuId: json["uu_id"] ?? "",
    name: json["name"] ?? "",
    contact: json["contact"] ?? "",
    email: json["email"] ?? "",
    alternateNumber: json["alternate_number"]?.toString(),
    isActive: json["is_active"] ?? false,
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "uu_id": uuId,
    "name": name,
    "contact": contact,
    "email": email,
    "alternate_number": alternateNumber,
    "is_active": isActive,
  };
}
