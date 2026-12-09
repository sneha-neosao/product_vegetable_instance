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
    importance: Importance.high,
    playSound: true);

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print('A bg message just showed up : ${message.messageId}');
  // If payload contains notification block, Firebase Android SDK handles system notification tray display.
  // We only trigger manual local notification for data-only payloads to avoid duplicates.
  if (message.notification == null) {
    NoficationService.initLocalNotifications();
    NoficationService.showLocalNotification(message);
  }
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  if (message.notification == null) {
    NoficationService.initLocalNotifications();
    NoficationService.showLocalNotification(message);
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  // ✅ Initialize Firebase
  try {
    await Firebase.initializeApp();

    final token = await NoficationService.getToken();
    print("FCM token: $token");

    // ✅ Configure Firebase Messaging
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // ✅ Initialize notification listener
    NoficationService.initNotificationListener();
  } catch (e) {
    print("⚠️ Firebase initialization failed (check google-services.json / DefaultFirebaseOptions): $e");
  }

  // ✅ Ensure HydratedBloc is initialized before using it
  HydratedBloc.storage = await HydratedStorage.build(
    storageDirectory: kIsWeb
        ? HydratedStorageDirectory.web
        : HydratedStorageDirectory((await getTemporaryDirectory()).path),
  );

  // ✅ Request notification permissions
  await NoficationService.requestNotificationPermission();

  // ✅ Request location permissions
  LocationPermission permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    await Geolocator.requestPermission();
  }

  // ✅ Get the FCM token
  final firebasetoken = await NoficationService.getToken();
  SessionManager.saveFirebaseToken(firebasetoken);

  // ✅ Initialize local notifications
  NoficationService.initLocalNotifications();

  // ✅ Initialize background tracking service (for tracking across killed/closed state)
  await initializeLocationBackgroundService();

  // ✅ Initialize GETIt service locators, and to define all services
  configureDepedencies();


  // //check shared preference for base url
  // String? savedBaseUrl = await SessionManager.getBaseUrl();
  // if(savedBaseUrl != null && savedBaseUrl.isNotEmpty){
  //   configureDefaultApi(savedBaseUrl);
  // }

  HydratedBloc.storage = await HydratedStorage.build(
    storageDirectory: kIsWeb
        ? HydratedStorageDirectory.web
        : HydratedStorageDirectory((await getTemporaryDirectory()).path),
  );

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
}
