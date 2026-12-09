import 'dart:async';
import 'package:vegetable_product_delivery_app/src/core/api/api_url.dart';
import 'package:vegetable_product_delivery_app/src/core/services/socket_connect_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../configs/injector/injector.dart';
import '../../configs/injector/injector_conf.dart';
import '../session/session_manager.dart';
import '../../routes/app_route_path.dart';

class ApiInterceptor extends Interceptor {
  final Dio dio;
  bool isRefreshing = false;
  bool _isLoggingOut = false;
  final List<void Function(String)> _requestsQueue = [];

  void _addToQueue(void Function(String) callback) {
    _requestsQueue.add(callback);
  }

  void _resolveQueue(String token) {
    for (var callback in _requestsQueue) {
      callback(token);
    }
    _requestsQueue.clear();
  }

  void _clearQueue() {
    _requestsQueue.clear();
  }

  ApiInterceptor(this.dio);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await SessionManager.getAuthToken();

    options.baseUrl = ApiUrl.baseUrl;

    bool skipAuth = options.path.contains('login') ||
        options.path.contains('/token/refresh') ||
        options.path.contains('/auth/refresh');

    if (!skipAuth && token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    super.onRequest(options, handler);
  }

  @override
  Future<void> onResponse(
    Response response,
    ResponseInterceptorHandler handler,
  ) async {
    final bool isAuthPath = response.requestOptions.path.contains('/auth/send-otp') ||
        response.requestOptions.path.contains('/auth/refresh') ||
        response.requestOptions.path.contains('/auth/verify-otp') ||
        response.requestOptions.path.contains('/auth/signup') ||
        response.requestOptions.path.contains('/token/refresh') ||
        response.requestOptions.path.contains('/auth/login');

    if (!isAuthPath && response.data is Map<String, dynamic>) {
      final data = response.data as Map<String, dynamic>;
      final statusStr = data['status']?.toString();
      final statusCodeStr = data['statusCode']?.toString();
      final codeStr = data['code']?.toString();

      if (statusStr == "401" || statusCodeStr == "401" || codeStr == "401") {
        print("🔥 ApiInterceptor.onResponse CALLED with status 401 in response payload");
        final retryResponse = await _handle401(response.requestOptions);
        if (retryResponse != null) {
          return handler.resolve(retryResponse);
        } else {
          return;
        }
      }
    }

    super.onResponse(response, handler);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    print(
      "🔥 ApiInterceptor.onError CALLED with status: ${err.response?.statusCode}",
    );

    // Avoid infinite loop
    if (err.requestOptions.path.contains('/auth/send-otp') ||
        err.requestOptions.path.contains('/auth/refresh') ||
        err.requestOptions.path.contains('/auth/verify-otp') ||
        err.requestOptions.path.contains('/auth/signup') ||
        err.requestOptions.path.contains('/token/refresh') ||
        err.requestOptions.path.contains('/auth/login')) {
      return handler.next(err);
    }

    if (err.response?.statusCode == 401) {
      final retryResponse = await _handle401(err.requestOptions);
      if (retryResponse != null) {
        return handler.resolve(retryResponse);
      } else {
        return;
      }
    }

    return handler.next(err);
  }

  Future<Response?> _handle401(RequestOptions requestOptions) async {
    if (_isLoggingOut) return null;

    if (!isRefreshing) {
      isRefreshing = true;

      final refreshToken = await SessionManager.getRefreshToken();
      print("refresh token: $refreshToken");

      if (refreshToken == null || refreshToken.isEmpty) {
        isRefreshing = false;
        await _logout();
        return null;
      }

      try {
        final refreshResponse = await dio.post(
          "${ApiUrl.baseUrl}/auth/refresh",
          data: {'refresh_token': refreshToken},
          options: Options(headers: {
            'accept': 'application/json',
            'Content-Type': 'application/json',
          }),
        );

        if (refreshResponse.statusCode == 200 &&
            refreshResponse.data != null &&
            refreshResponse.data['status']?.toString() != "401" &&
            refreshResponse.data['data'] != null) {
          final newToken = refreshResponse.data['data']['access_token'];
          final newRefreshToken = refreshResponse.data['data']['refresh_token'];
          print("new token after refresh token api called: $newToken");

          if (newToken != null) {
            await SessionManager.saveSessionId(newToken.toString());
          }
          if (newRefreshToken != null) {
            await SessionManager.saveRefreshToken(newRefreshToken.toString());
          }

          dio.options.headers['Authorization'] = 'Bearer $newToken';

          isRefreshing = false;
          _resolveQueue(newToken.toString());

          requestOptions.headers['Authorization'] = 'Bearer $newToken';
          return await dio.fetch(requestOptions);
        } else {
          isRefreshing = false;
          _clearQueue();
          await _logout();
          return null;
        }
      } catch (e) {
        isRefreshing = false;
        _clearQueue();
        await _logout();
        return null;
      }
    } else {
      // Add to queue and wait for refresh
      return await _retryRequest(requestOptions);
    }
  }

  Future<Response> _retryRequest(RequestOptions requestOptions) {
    final responseCompleter = Completer<Response>();

    _addToQueue((newToken) async {
      requestOptions.headers['Authorization'] = 'Bearer $newToken';
      try {
        final response = await dio.fetch(requestOptions);
        responseCompleter.complete(response);
      } catch (e) {
        responseCompleter.completeError(e);
      }
    });

    return responseCompleter.future;
  }

  Future<void> _logout() async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;

    print("🔴 LOGOUT triggered in ApiInterceptor");

    try {
      getIt<TrackingSocketService>().disconnect();
    } catch (e) {
      print("Error disconnecting socket on logout: $e");
    }

    // 1️⃣ Clear secure storage
    await SessionManager.saveLoginStatus(false);
    await SessionManager.clear();

    // 2️⃣ Clear Dio in-memory auth header
    dio.options.headers.remove('Authorization');

    // 3️⃣ Navigate to login using GoRouter
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = globalNavigator.currentContext;
      print("🔴 Navigation Context: $context");
      if (context != null) {
        // Close any open dialogs/bottom sheets on the root navigator
        Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);

        context.go(AppRoute.login.path);
      }
      _isLoggingOut = false;
    });
  }
}
