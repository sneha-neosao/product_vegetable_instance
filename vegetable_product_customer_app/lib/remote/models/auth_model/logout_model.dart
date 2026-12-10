import 'dart:convert';

LogoutModel logoutModelFromJson(String str) =>
    LogoutModel.fromJson(json.decode(str));

String logoutModelToJson(LogoutModel data) => json.encode(data.toJson());

class LogoutModel {
  final int status;
  final String message;
  final Map<String, dynamic>? data;

  LogoutModel({
    required this.status,
    required this.message,
    this.data,
  });

  factory LogoutModel.fromJson(Map<String, dynamic> json) => LogoutModel(
        status: json["status"] ?? 0,
        message: json["message"] ?? "",
        data: json["data"] is Map<String, dynamic>
            ? json["data"] as Map<String, dynamic>
            : {},
      );

  Map<String, dynamic> toJson() => {
        "status": status,
        "message": message,
        "data": data,
      };
}
