import 'package:vegetable_product_app/config/injector_conf.dart';
import 'package:vegetable_product_app/core/storage/food_cart_db.dart';
import 'package:vegetable_product_app/core/storage/secure_storage.dart';
import 'package:vegetable_product_app/features/cart/bloc/cart_bloc.dart';
import 'package:vegetable_product_app/routes/app_route_path.dart';
import 'package:vegetable_product_app/routes/routes.dart';
import 'package:dio/dio.dart';
import '../../utils/logger.dart';
import './api_url.dart';

/// Dio interceptor that:
///  - Attaches the Bearer token to every request.
///  - Logs requests and errors.
///  - Automatically intercepts 401 Unauthorized responses from any screen.
///  - Attempts to refresh the access token.
///  - If refresh token also returns 401 / fails:
///      1) Calls the logout API
///      2) Clears all session & cart storage
///      3) Navigates user to login screen globally from any screen.
class ApiInterceptor extends Interceptor {
  final Dio dio;

  static Future<bool>? _activeRefreshFuture;
  static bool _isLoggingOut = false;

  ApiInterceptor(this.dio);

  bool _isAuthEndpoint(RequestOptions options) {
    final path = options.path;
    final uriStr = options.uri.toString();
    return path.contains('/auth/send-otp') ||
        path.contains('/auth/verify-otp') ||
        path.contains('/auth/register') ||
        path.contains('/auth/refresh') ||
        path.contains('/auth/logout') ||
        uriStr.contains('/auth/send-otp') ||
        uriStr.contains('/auth/verify-otp') ||
        uriStr.contains('/auth/register') ||
        uriStr.contains('/auth/refresh') ||
        uriStr.contains('/auth/logout');
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await SecureStorage.getAccessToken();
    final guestToken = await SecureStorage.getOrCreateGuestToken();

    options.headers['X-Guest-Token'] = guestToken;

    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
      logger.d('🔑 ApiInterceptor: Token attached to ${options.method} ${options.uri}');
    } else {
      logger.w('🔑 ApiInterceptor: No token — sending unauthenticated (guest: $guestToken) ${options.method} ${options.uri}');
    }

    options.baseUrl = ApiUrl.baseUrl;
    logger.i('➡️ ApiInterceptor: ${options.method} ${options.uri}');
    super.onRequest(options, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) async {
    logger.i(
      '⬅️ ApiInterceptor: ${response.statusCode} ${response.requestOptions.method} ${response.requestOptions.uri}',
    );

    // Skip if internal auth bypass is set or if this was an auth flow endpoint
    if (response.requestOptions.extra['skipAuthInterceptor'] == true ||
        _isAuthEndpoint(response.requestOptions)) {
      return super.onResponse(response, handler);
    }

    // Handle internal 401 status even if HTTP status is 200
    if (response.data is Map<String, dynamic> && response.data['status'] == 401) {
      logger.w(
        '🔄 ApiInterceptor: Internal 401 detected in response body — attempting token refresh...',
      );
      final refreshed = await _handle401();

      if (refreshed) {
        final newToken = await SecureStorage.getAccessToken();
        logger.i('✅ ApiInterceptor: Token refreshed — retrying original request');

        final opts = response.requestOptions;
        opts.headers['Authorization'] = 'Bearer $newToken';

        try {
          final retryResponse = await dio.fetch(opts);
          return handler.resolve(retryResponse);
        } catch (e) {
          logger.e('❌ ApiInterceptor: Retry after refresh failed — $e');
          return handler.next(response);
        }
      } else {
        // Logout & redirect was already executed by _handle401()
        return handler.next(response);
      }
    }

    super.onResponse(response, handler);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    logger.e(
      '❌ ApiInterceptor: ERROR ${err.response?.statusCode} — ${err.message} [${err.requestOptions.method} ${err.requestOptions.uri}]',
    );

    // Skip if internal auth bypass is set or if this was an auth flow endpoint
    if (err.requestOptions.extra['skipAuthInterceptor'] == true ||
        _isAuthEndpoint(err.requestOptions)) {
      return handler.next(err);
    }

    if (err.response?.statusCode == 401) {
      logger.w('🔄 ApiInterceptor: 401 detected — attempting token refresh...');
      final refreshed = await _handle401();

      if (refreshed) {
        final newToken = await SecureStorage.getAccessToken();
        logger.i('✅ ApiInterceptor: Token refreshed — retrying original request');

        final opts = err.requestOptions;
        opts.headers['Authorization'] = 'Bearer $newToken';

        try {
          final response = await dio.fetch(opts);
          return handler.resolve(response);
        } catch (retryError) {
          logger.e('❌ ApiInterceptor: Retry request failed — $retryError');
          if (retryError is DioException) {
            return handler.next(retryError);
          }
          return handler.next(err);
        }
      } else {
        // Logout & redirect was already executed by _handle401()
        return handler.next(err);
      }
    }

    return handler.next(err);
  }

  /// Thread-safe 401 handler ensuring only ONE refresh runs at a time.
  Future<bool> _handle401() async {
    if (_activeRefreshFuture != null) {
      logger.d('⏳ ApiInterceptor: Refresh already in flight — awaiting active future');
      return await _activeRefreshFuture!;
    }

    _activeRefreshFuture = _refreshToken();
    try {
      final success = await _activeRefreshFuture!;
      if (!success) {
        logger.w('🔄 ApiInterceptor: Refresh token failed or returned 401 — triggering logout flow');
        await performLogoutAndRedirect();
      }
      return success;
    } finally {
      _activeRefreshFuture = null;
    }
  }

  /// Calls refresh endpoint using a clean Dio client to avoid recursive interceptor loops.
  Future<bool> _refreshToken() async {
    try {
      final refreshToken = await SecureStorage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        logger.w('🔄 ApiInterceptor: No refresh token available');
        return false;
      }

      logger.d('🔄 ApiInterceptor: Calling refresh token endpoint');
      final refreshDio = Dio(
        BaseOptions(
          baseUrl: ApiUrl.baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        ),
      );

      Response? response;
      try {
        response = await refreshDio.post(
          ApiUrl.refreshToken,
          data: {
            'refresh': refreshToken,
            'refresh_token': refreshToken,
          },
        );
      } on DioException catch (dioErr) {
        if (dioErr.response?.statusCode == 404 &&
            ApiUrl.refreshToken != ApiUrl.legacyRefreshToken) {
          logger.w(
            '🔄 ApiInterceptor: ${ApiUrl.refreshToken} returned 404, trying legacy ${ApiUrl.legacyRefreshToken}...',
          );
          response = await refreshDio.post(
            ApiUrl.legacyRefreshToken,
            data: {
              'refresh': refreshToken,
              'refresh_token': refreshToken,
            },
          );
        } else {
          rethrow;
        }
      }

      if (response == null ||
          (response.statusCode != 200 && response.statusCode != 201)) {
        logger.e('❌ ApiInterceptor: Refresh failed with HTTP status ${response?.statusCode}');
        return false;
      }

      final dynamic data = response.data;
      if (data is Map<String, dynamic> &&
          data.containsKey('status') &&
          data['status'] != 200 &&
          data['status'] != 201) {
        logger.e('❌ ApiInterceptor: Refresh returned error body status ${data['status']}');
        return false;
      }

      final Map<String, dynamic>? tokenData =
          (data is Map<String, dynamic> && data['data'] is Map<String, dynamic>)
              ? (data['data'] as Map<String, dynamic>)
              : (data is Map<String, dynamic> ? data : null);

      final newAccessToken =
          (tokenData?['access_token'] ?? tokenData?['accessToken']) as String?;
      final newRefreshToken =
          (tokenData?['refresh_token'] ?? tokenData?['refreshToken']) as String?;

      if (newAccessToken == null || newAccessToken.isEmpty) {
        logger.e('❌ ApiInterceptor: Refresh response missing new access token: $data');
        return false;
      }

      await SecureStorage.saveAccessToken(newAccessToken);
      if (newRefreshToken != null && newRefreshToken.isNotEmpty) {
        await SecureStorage.saveRefreshToken(newRefreshToken);
      }

      logger.i('✅ ApiInterceptor: Token refreshed successfully');
      return true;
    } catch (e) {
      logger.e('❌ ApiInterceptor: Token refresh exception — $e');
      return false;
    }
  }

  /// Calls the Logout API, clears session storage and cart, and navigates to LoginScreen globally.
  static Future<void> performLogoutAndRedirect() async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;

    try {
      logger.w('🚪 ApiInterceptor: Calling logout API...');
      final token = await SecureStorage.getAccessToken();
      final guestToken = await SecureStorage.getOrCreateGuestToken();

      try {
        final logoutDio = Dio(
          BaseOptions(
            baseUrl: ApiUrl.baseUrl,
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 10),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'X-Guest-Token': guestToken,
              if (token != null && token.isNotEmpty)
                'Authorization': 'Bearer $token',
            },
          ),
        );

        final response = await logoutDio.post(ApiUrl.logout);
        logger.i('✅ ApiInterceptor: Logout API returned status ${response.statusCode}');
      } catch (logoutError) {
        logger.w('⚠️ ApiInterceptor: Logout API call completed with error: $logoutError');
      }

      logger.i('🧹 ApiInterceptor: Clearing local session and storage...');
      await SecureStorage.clearAll();

      try {
        await SecureStorage.deleteCartData(isFood: true);
        await SecureStorage.deleteCartData(isFood: false);
      } catch (_) {}

      try {
        await FoodCartDb.instance.clearCart();
      } catch (_) {}

      if (getIt.isRegistered<CartBloc>()) {
        try {
          getIt<CartBloc>().resetCachedCart();
        } catch (_) {}
      }

      logger.i('📲 ApiInterceptor: Redirecting to login screen (${AppRoutePath.login})...');
      try {
        AppRoutes.navigatorKey.currentState?.popUntil((route) => route.isFirst);
      } catch (e) {
        logger.w('⚠️ ApiInterceptor: popUntil error: $e');
      }

      if (getIt.isRegistered<AppRoutes>()) {
        getIt<AppRoutes>().router.go(AppRoutePath.login);
      }
    } catch (e) {
      logger.e('❌ ApiInterceptor: Error during logout and redirect — $e');
      try {
        if (getIt.isRegistered<AppRoutes>()) {
          getIt<AppRoutes>().router.go(AppRoutePath.login);
        }
      } catch (_) {}
    } finally {
      _isLoggingOut = false;
    }
  }
}
