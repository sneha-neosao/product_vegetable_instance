import 'dart:convert';

class AppUpdateResponse {
  final int status;
  final String message;
  final DeliveryAppData? data;

  AppUpdateResponse({
    required this.status,
    required this.message,
    this.data,
  });

  factory AppUpdateResponse.fromRawJson(String str) =>
      AppUpdateResponse.fromJson(json.decode(str));

  String toRawJson() => json.encode(toJson());

  factory AppUpdateResponse.fromJson(Map<String, dynamic> json) {
    return AppUpdateResponse(
      status: json["status"] is int
          ? json["status"]
          : (int.tryParse(json["status"]?.toString() ?? '') ?? 0),
      message: json["message"]?.toString() ?? "",
      data: json["data"] != null ? DeliveryAppData.fromJson(json["data"]) : null,
    );
  }

  Map<String, dynamic> toJson() => {
    "status": status,
    "message": message,
    "data": data?.toJson(),
  };
}

class DeliveryAppData {
  final AppVersion androidAppVersion;
  final AppVersion iosAppVersion;

  DeliveryAppData({
    required this.androidAppVersion,
    required this.iosAppVersion,
  });

  factory DeliveryAppData.fromJson(dynamic json) {
    if (json is Map<String, dynamic>) {
      return DeliveryAppData(
        androidAppVersion: AppVersion.fromJson(json["android_app_version"]),
        iosAppVersion: AppVersion.fromJson(json["ios_app_version"]),
      );
    }
    return DeliveryAppData(
      androidAppVersion: AppVersion.fromJson(null),
      iosAppVersion: AppVersion.fromJson(null),
    );
  }

  Map<String, dynamic> toJson() => {
    "android_app_version": androidAppVersion.toJson(),
    "ios_app_version": iosAppVersion.toJson(),
  };
}

class AppVersion {
  final String version;
  final bool forceUpdate;
  final String updateMessage;
  final String storeLink;

  AppVersion({
    required this.version,
    required this.forceUpdate,
    required this.updateMessage,
    required this.storeLink,
  });

  factory AppVersion.fromJson(dynamic json) {
    if (json == null) {
      return AppVersion(
        version: "",
        forceUpdate: false,
        updateMessage: "",
        storeLink: "",
      );
    }
    if (json is String) {
      return AppVersion(
        version: json.trim(),
        forceUpdate: false,
        updateMessage: "",
        storeLink: "",
      );
    }
    if (json is Map<String, dynamic>) {
      return AppVersion(
        version: json["version"]?.toString() ?? json["app_version"]?.toString() ?? "",
        forceUpdate: json["force_update"] == true ||
            json["is_force_update"] == true ||
            json["force"] == true,
        updateMessage: json["update_message"]?.toString() ?? json["message"]?.toString() ?? "",
        storeLink: json["store_link"]?.toString() ?? json["link"]?.toString() ?? "",
      );
    }
    return AppVersion(
      version: json.toString(),
      forceUpdate: false,
      updateMessage: "",
      storeLink: "",
    );
  }

  Map<String, dynamic> toJson() => {
    "version": version,
    "force_update": forceUpdate,
    "update_message": updateMessage,
    "store_link": storeLink,
  };
}
