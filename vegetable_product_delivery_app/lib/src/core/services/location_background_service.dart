import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocationBackgroundConstants {
  static const String keyTrackingActive = 'bg_tracking_active';
  static const String keySocketUrl = 'bg_socket_url';
  static const String keyJwtToken = 'bg_jwt_token';
  static const String keyDeliveryBoyId = 'bg_delivery_boy_id';
  static const String keyDeliveryId = 'bg_delivery_id';
  static const String keyActiveOrderIds = 'bg_active_order_ids';
  static const String notificationChannelId = 'delivery_tracking_channel';
  static const int notificationId = 888;
}

/// Initialize the background tracking service configuration.
Future<void> initializeLocationBackgroundService() async {
  final service = FlutterBackgroundService();

  // Create high-priority notification channel for Android
  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    LocationBackgroundConstants.notificationChannelId,
    'NS Delivery - Live Tracking',
    description: 'Background service for active delivery duty',
    importance: Importance.low,
    showBadge: false,
  );

  final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onBackgroundServiceStart,
      autoStart: false,
      isForegroundMode: true,
      notificationChannelId: LocationBackgroundConstants.notificationChannelId,
      initialNotificationTitle: 'NS Delivery - Active Duty',
      initialNotificationContent: 'Ready for delivery assignments.',
      foregroundServiceNotificationId:
          LocationBackgroundConstants.notificationId,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: false,
      onForeground: onBackgroundServiceStart,
      onBackground: onIosBackground,
    ),
  );
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  return true;
}

@pragma('vm:entry-point')
void onBackgroundServiceStart(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();

  debugPrint('LocationBackgroundService: Background Service Started');

  // Listen for service stop
  service.on('stop_service').listen((_) async {
    debugPrint('LocationBackgroundService: Stop service requested.');
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(LocationBackgroundConstants.keyTrackingActive, false);
      await prefs.remove(LocationBackgroundConstants.keyActiveOrderIds);
    } catch (_) {}
    service.stopSelf();
  });
}
