import 'package:flutter/foundation.dart';
import 'package:vegetable_product_delivery_app/src/remote/models/auth_model/Login_response.dart';
import 'package:fpdart/fpdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../errors/failures.dart';
import '../utils/failure_converter.dart';

/// session for managing the data locally
class SessionManager {
  static final ValueNotifier<String?> autoAssignModeNotifier = ValueNotifier<String?>(null);
  static final ValueNotifier<String?> deliveryTypeNotifier = ValueNotifier<String?>(null);
  static final ValueNotifier<int> refreshDashboardNotifier = ValueNotifier<int>(0);

  static void refreshDashboard() {
    refreshDashboardNotifier.value++;
  }

  static Future<bool> checkIsKeyPresent(String key) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(key);
  }

  static saveLoginStatus(bool isLoggedIn) async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setBool("isLoggedIn", isLoggedIn);
  }

  static Future<bool?> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool("isLoggedIn");
  }

  static saveSessionId(String? token) async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString("token", token ?? "");
  }

  static Future<String?> getAuthToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("token");
  }

  static saveRefreshToken(String? token) async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString("refreshToken", token ?? "");
  }

  static Future<String?> getRefreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("refreshToken");
  }

  static Future<void> saveUserSession(LoginResponse value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("userSession", value.toRawJson());
    deliveryTypeNotifier.value = value.data?.deliveryBoy?.deliveryType;
  }

  static Future<LoginResponse?> getUserSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString("userSession");
    if (raw == null) return null;
    final session = LoginResponse.fromRawJson(raw);
    if (deliveryTypeNotifier.value != session.data?.deliveryBoy?.deliveryType) {
      deliveryTypeNotifier.value = session.data?.deliveryBoy?.deliveryType;
    }
    return session;
  }

  static saveFirebaseToken(String? firebasetoken) async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString("firebasetoken", firebasetoken!);
  }

  static Future<String?> getFirebaseToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("firebasetoken");
  }

  static Future<void> saveAutoAssignMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("autoAssignMode", mode);
    autoAssignModeNotifier.value = mode;
  }

  static Future<String?> getAutoAssignMode() async {
    final prefs = await SharedPreferences.getInstance();
    final mode = prefs.getString("autoAssignMode");
    if (autoAssignModeNotifier.value != mode) {
      autoAssignModeNotifier.value = mode;
    }
    return mode;
  }

  static Future<void> saveCredentials(String username, String password) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("saved_username", username);
    await prefs.setString("saved_password", password);
  }

  static Future<Map<String, String>?> getSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString("saved_username");
    final password = prefs.getString("saved_password");
    if (username != null && password != null) {
      return {'username': username, 'password': password};
    }
    return null;
  }

  static Future<Either<Failure, void>> clear() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Backup credentials before clearing
    final username = prefs.getString("saved_username");
    final password = prefs.getString("saved_password");
    
    final success = await prefs.clear();
    autoAssignModeNotifier.value = null;
    deliveryTypeNotifier.value = null;
    
    // Restore credentials
    if (username != null && password != null) {
      await prefs.setString("saved_username", username);
      await prefs.setString("saved_password", password);
    }

    if (success) {
      return const Right(null);
    } else {
      return Left(ServerFailure(mapFailureToMessage(ServerFailure(""))));
    }
  }
}

