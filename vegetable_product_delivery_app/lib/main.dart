import 'dart:async';

import 'package:vegetable_product_delivery_app/src/app.dart';
import 'package:vegetable_product_delivery_app/src/configs/injector/injector_conf.dart';

import 'src/core/constants/list_translation_locale.dart';
import 'src/core/services/location_background_service.dart';
import 'src/core/services/notification_service.dart';
import 'src/core/session/session_manager.dart';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tanstack_query/tanstack_query.dart';

const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'high_importance_channel', // id
  'High Importance Notifications', // title
  description:
      'This channel is used for important notifications.', // description
  importance: Importance.max,
  playSound: true,
  sound: RawResourceAndroidNotificationSound('notification_bell'),
  enableVibration: true,
);

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print('A bg message just showed up : ${message.messageId}');
  // If payload contains notification block, Firebase Android SDK handles system notification tray display.
  // We only trigger manual local notification for data-only payloads to avoid duplicates.
  if (message.notification == null) {
    await NoficationService.initLocalNotifications();
    NoficationService.showLocalNotification(message);
  }
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  if (message.notification == null) {
    await NoficationService.initLocalNotifications();
    NoficationService.showLocalNotification(message);
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  // ✅ Initialize Firebase
  try {
    await Firebase.initializeApp();

    // ✅ Configure Firebase Messaging
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  } catch (e) {
    print(
      "⚠️ Firebase initialization failed (check google-services.json / DefaultFirebaseOptions): $e",
    );
  }

  // ✅ Ensure HydratedBloc is initialized before using it
  HydratedBloc.storage = await HydratedStorage.build(
    storageDirectory: kIsWeb
        ? HydratedStorageDirectory.web
        : HydratedStorageDirectory((await getTemporaryDirectory()).path),
  );

  // ✅ Initialize GETIt service locators, and to define all services
  configureDepedencies();

  // //check shared preference for base url
  // String? savedBaseUrl = await SessionManager.getBaseUrl();
  // if(savedBaseUrl != null && savedBaseUrl.isNotEmpty){
  //   configureDefaultApi(savedBaseUrl);
  // }

  runApp(
    QueryClientProvider(
      client: QueryClient(),
      child: EasyLocalization(
        supportedLocales: const [englishLocale],
        path: "assets/translations",
        startLocale: englishLocale,
        child: const MyApp(),
      ),
    ),
  );
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _initializeDeferredServices();
  });
}

void _initializeDeferredServices() {
  try {
    NoficationService.initNotificationListener();
  } catch (e) {
    debugPrint('Notification listener initialization failed: $e');
  }
  unawaited(_requestPermissions());
  unawaited(_saveFirebaseToken());
  unawaited(_initializeBackgroundTracking());
}

Future<void> _requestPermissions() async {
  try {
    await NoficationService.requestNotificationPermission();
  } catch (e) {
    debugPrint('Notification permission request failed: $e');
  }

  try {
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      await Geolocator.requestPermission();
    }
  } catch (e) {
    debugPrint('Location permission request failed: $e');
  }

  try {
    await NoficationService.initLocalNotifications();
  } catch (e) {
    debugPrint('Local notification initialization failed: $e');
  }
}

Future<void> _saveFirebaseToken() async {
  try {
    final token = await NoficationService.getToken();
    if (token != null && token.isNotEmpty) {
      await SessionManager.saveFirebaseToken(token);
    }
  } catch (e) {
    debugPrint('FCM token initialization failed: $e');
  }
}

Future<void> _initializeBackgroundTracking() async {
  try {
    await initializeLocationBackgroundService();
  } catch (e) {
    debugPrint('Background tracking initialization failed: $e');
  }
}
