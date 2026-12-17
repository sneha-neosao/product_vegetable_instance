import 'dart:async';

import 'package:device_preview/device_preview.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import './config/injector_conf.dart';
import './routes/routes.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import './features/cart/bloc/cart_bloc.dart';
import './features/cart/bloc/food_cart_bloc.dart';

import './features/cart/data/cart_data.dart';
import './features/wishlist/bloc/wishlist_bloc.dart';
import './core/storage/secure_storage.dart';
// removed unused imports
import './routes/app_route_path.dart';

import 'dart:convert';

import './core/utils/logger.dart';
import './core/utils/profile_image_notifier.dart';
import './core/connectivity/connectivity_bloc.dart';
import './core/connectivity/connectivity_state.dart';
import './core/connectivity/connectivity_event.dart';
import 'widgets/no_internet_screen.dart';
import './features/address/bloc/address_bloc.dart';
import './core/utils/responsive_utils.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import './core/services/notification_service.dart';

const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'high_importance_channel', // id
  'High Importance Notifications', // title
  description:
      'This channel is used for important notifications.', // description
  importance: Importance.high,
  playSound: true,
);

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  print('A bg message just showed up :  ${message.messageId}');
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  logger.i('🚀 App: Starting MyViggies...');

  try {
    configureDependencies();
    logger.d('⚙️ App: Dependencies configured via GetIt');
  } catch (e) {
    logger.e('⚙️ App: Dependencies configuration error: $e');
  }

  AppRoutes.initialRoute = AppRoutePath.splash;

  runApp(const MyViggiesApp());
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _initializeDeferredStartup();
  });
  // runApp(
  //   DevicePreview(
  //     enabled: !kReleaseMode,
  //       builder: (context) => const MyViggiesApp(),
  //   ),
  // );
}

void _initializeDeferredStartup() {
  unawaited(_restoreCartState());
  unawaited(_loadProfileImage());

  NoficationService.initNotificationListener();
  NoficationService.initLocalNotifications();
  unawaited(_requestNotificationPermission());
  unawaited(_saveFirebaseToken());
}

Future<void> _restoreCartState() async {
  try {
    await loadCartFromStorage();
    logger.d('🛒 App: Local cart loaded — ${globalCart.length} item(s)');

    final foodData = await SecureStorage.getCartData(isFood: true);
    if (foodData != null && foodData.isNotEmpty) {
      final decoded = jsonDecode(foodData);
      final items = decoded['data']?['items'] as List?;
      if (items != null && items.isNotEmpty) {
        toggleFoodCartMode(true);
        logger.i('🛒 App: Startup cart mode set to FOOD (local items found)');
      }
    }

    if (!isFoodCart) {
      final groceryData = await SecureStorage.getCartData(isFood: false);
      if (groceryData != null && groceryData.isNotEmpty) {
        final decoded = jsonDecode(groceryData);
        final items = decoded['data']?['items'] as List?;
        if (items != null && items.isNotEmpty) {
          toggleFoodCartMode(false);
          logger.i(
            '🛒 App: Startup cart mode set to GROCERY (local items found)',
          );
        }
      }
    }
  } catch (e) {
    logger.e('🛒 App: Error restoring cart state — $e');
  }
}

Future<void> _loadProfileImage() async {
  try {
    await ProfileImageNotifier.load();
    logger.d('👤 App: Profile image notifier initialized');
  } catch (e) {
    logger.e('👤 App: Error initializing profile image notifier: $e');
  }
}

Future<void> _requestNotificationPermission() async {
  try {
    await NoficationService.requestNotificationPermission();
  } catch (e) {
    logger.e('🔔 App: Error requesting notification permission: $e');
  }
}

Future<void> _saveFirebaseToken() async {
  try {
    final token = await NoficationService.getToken().timeout(
      const Duration(seconds: 3),
    );
    if (token != null && token.isNotEmpty) {
      await SecureStorage.saveFirebaseToken(token);
    }
  } catch (e) {
    logger.e('🔔 App: Error getting FCM token on startup: $e');
  }
}

class MyViggiesApp extends StatelessWidget {
  const MyViggiesApp({super.key});

  @override
  Widget build(BuildContext context) {
    logger.d('🏗️ MyViggiesApp: build() called');
    final appRoutes = getIt<AppRoutes>();

    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFFC8019), // Swiggy Orange
      primary: const Color(0xFFFC8019),
      secondary: const Color(0xFF2E7D32), // Grocery Green
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: getIt<CartBloc>()),
        BlocProvider.value(value: getIt<FoodCartBloc>()),
        BlocProvider.value(value: getIt<WishlistBloc>()),
        BlocProvider.value(value: getIt<ConnectivityBloc>()),
        BlocProvider.value(value: getIt<AddressBloc>()),
      ],

      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: colorScheme,
          useMaterial3: true,
          scaffoldBackgroundColor: Colors.grey.shade50,
          dialogTheme: const DialogThemeData(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
          ),
          textTheme: GoogleFonts.interTextTheme(Theme.of(context).textTheme)
              .apply(bodyColor: Colors.black87, displayColor: Colors.black87),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            elevation: 0,
            iconTheme: IconThemeData(color: Colors.black87),
            titleTextStyle: TextStyle(
              color: Colors.black87,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: {
              TargetPlatform.android: ZoomPageTransitionsBuilder(),
              // TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
            },
          ),
        ),
        routerConfig: appRoutes.router,
        builder: (context, child) {
          Responsive.init(context);
          return Stack(
            children: [
              child ?? const SizedBox.shrink(),
              BlocBuilder<ConnectivityBloc, ConnectivityState>(
                builder: (context, state) {
                  if (state is ConnectivityDisconnected) {
                    return NoInternetScreen(
                      onRetry: () {
                        context.read<ConnectivityBloc>().add(
                          CheckConnectivity(),
                        );
                      },
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
