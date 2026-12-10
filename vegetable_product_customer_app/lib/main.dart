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
import './features/address/bloc/address_event.dart';
import './core/utils/responsive_utils.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import './core/services/notification_service.dart';

const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'high_importance_channel', // id
  'High Importance Notifications', // title
  description: 'This channel is used for important notifications.', // description
  importance: Importance.high,
  playSound: true,
);

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print('A bg message just showed up :  ${message.messageId}');
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Initialize Firebase safely with timeout
  try {
    await Firebase.initializeApp().timeout(const Duration(seconds: 3));
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    NoficationService.initNotificationListener();
  } catch (e) {
    print("⚠️ Firebase initialization failed or timed out: $e");
  }

  // ✅ Fetch FCM Token asynchronously without blocking app launch
  NoficationService.getToken().timeout(const Duration(seconds: 3)).then((token) {
    if (token != null && token.isNotEmpty) {
      print("FCM token obtained: $token");
      SecureStorage.saveFirebaseToken(token);
    }
  }).catchError((e) {
    print("⚠️ Error getting FCM token on startup: $e");
  });

  // ✅ Initialize local notifications safely
  try {
    NoficationService.initLocalNotifications();
  } catch (e) {
    print("⚠️ Local notifications init error: $e");
  }

  logger.i('🚀 App: Starting MyViggies...');

  try {
    configureDependencies();
    logger.d('⚙️ App: Dependencies configured via GetIt');
  } catch (e) {
    logger.e('⚙️ App: Dependencies configuration error: $e');
  }

  try {
    await loadCartFromStorage();
    logger.d('🛒 App: Local cart loaded — ${globalCart.length} item(s)');
  } catch (e) {
    logger.e('🛒 App: Error loading cart from storage: $e');
  }

  // Determine persistent isFoodCart state on startup
  try {
    final foodData = await SecureStorage.getCartData(isFood: true);
    if (foodData != null && foodData.isNotEmpty) {
      final decoded = jsonDecode(foodData);
      final items = decoded['data']?['items'] as List?;
      if (items != null && items.isNotEmpty) {
        toggleFoodCartMode(true);
        logger.i('🛒 App: Startup cart mode set to FOOD (local items found)');
      }
    }
    
    // If food cart not found/empty, check grocery cart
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
    logger.e('🛒 App: Error determining startup cart mode — $e');
  }

  AppRoutes.initialRoute = AppRoutePath.splash;

  bool isLoggedIn = false;
  try {
    isLoggedIn = await SecureStorage.isLoggedIn();
  } catch (e) {
    logger.e('🔐 App: Error checking login status: $e');
  }

  logger.i(
    '🔐 App: Login status = $isLoggedIn → initial route = ${AppRoutes.initialRoute}',
  );

  if (isLoggedIn) {
    NoficationService.updateTokenOnServer();
  }

  // Load saved profile image into global notifier
  try {
    await ProfileImageNotifier.load();
    logger.d('👤 App: Profile image notifier initialized');
  } catch (e) {
    logger.e('👤 App: Error initializing profile image notifier: $e');
  }

  runApp(
    MyViggiesApp(isLoggedIn: isLoggedIn),
  );
  // runApp(
  //   DevicePreview(
  //     enabled: !kReleaseMode,
  //     builder: (context) => MyViggiesApp(isLoggedIn: isLoggedIn),
  //   ),
  // );
}

class MyViggiesApp extends StatelessWidget {
  final bool? isLoggedIn;
  const MyViggiesApp({super.key, this.isLoggedIn});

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
        BlocProvider.value(
          value: getIt<WishlistBloc>(),
        ),
        BlocProvider.value(value: getIt<ConnectivityBloc>()),
        BlocProvider.value(
          value: isLoggedIn!
              ? (getIt<AddressBloc>()..add(FetchAddressList()))
              : getIt<AddressBloc>(),
        ),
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
          textTheme: GoogleFonts.interTextTheme(
            Theme.of(context).textTheme,
          ).apply(bodyColor: Colors.black87, displayColor: Colors.black87),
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
