import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class NoficationService {
  /// Stream controller for incoming foreground / opened notifications
  static final StreamController<RemoteMessage> _onMessageStreamController =
      StreamController<RemoteMessage>.broadcast();
  static Stream<RemoteMessage> get onMessageStream =>
      _onMessageStreamController.stream;

  /// ✅ Declare the local notification plugin here
  static final FlutterLocalNotificationsPlugin
  _flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  static Future<void> requestNotificationPermission() async {
    /// Request permission for notifications
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    await messaging.setForegroundNotificationPresentationOptions(
      alert: false, // Prevent FCM SDK from showing duplicate heads-up in foreground
      badge: true,
      sound: false,
    );

    NotificationSettings settings = await FirebaseMessaging.instance
        .requestPermission(
          alert: true,
          announcement: false,
          badge: true,
          carPlay: false,
          criticalAlert: false,
          provisional: false,
          sound: true,
        );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('User granted permission');
    } else if (settings.authorizationStatus ==
        AuthorizationStatus.provisional) {
      print('User granted provisional permission');
    } else {
      print('User declined or has not accepted permission');
    }

    // Explicitly request Android 13+ (API 33+) native POST_NOTIFICATIONS runtime permission
    try {
      final androidImplementation = _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidImplementation?.requestNotificationsPermission();
    } catch (e) {
      print('Error requesting Android 13+ notification permission: $e');
    }
  }

  static Future<String?> getToken() async {
    try {
      FirebaseMessaging messaging = FirebaseMessaging.instance;
      String? token = await messaging.getToken();
      print("FCM Token: $token");
      return token;
    } catch (e) {
      print("Error getting FCM token: $e");
      return null;
    }
  }

  /// ✅ Initialize local notifications and create the custom sound channel
  static Future<void> initLocalNotifications() async {
    const AndroidInitializationSettings androidInitializationSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings =
        InitializationSettings(android: androidInitializationSettings);

    await _flutterLocalNotificationsPlugin.initialize(initializationSettings);

    final androidImplementation = _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    const AndroidNotificationChannel highImportanceChannel =
        AndroidNotificationChannel(
      'high_importance_channel',
      'High Importance Notifications',
      description: 'Critical notifications for new order assignments',
      importance: Importance.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound('notification_bell'),
      enableVibration: true,
    );

    const AndroidNotificationChannel generalChannel =
        AndroidNotificationChannel(
      'general_channel',
      'General',
      description: 'General app notifications',
      importance: Importance.low,
      playSound: true,
      enableVibration: true,
    );

    const AndroidNotificationChannel orderChannel = AndroidNotificationChannel(
      'order_assignment_channel_v2',
      'Order Assignments',
      description: 'Critical notifications for new order assignments',
      importance: Importance.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound('notification_bell'),
      enableVibration: true,
    );

    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey('high_importance_channel_bell_v1')) {
      await androidImplementation?.deleteNotificationChannel(
        'high_importance_channel',
      );
      await prefs.setBool('high_importance_channel_bell_v1', true);
    }

    await androidImplementation?.createNotificationChannel(highImportanceChannel);
    await androidImplementation?.createNotificationChannel(generalChannel);
    await androidImplementation?.createNotificationChannel(orderChannel);

    print("Notification channels initialized.");
  }

  /// Stop all active notification sounds/alerts
  static void cancelAll() {
    _flutterLocalNotificationsPlugin.cancelAll();
    print("🔔 All notifications cancelled.");
  }

  static void showLocalNotification(RemoteMessage message) async {
    // Skip manual local notification on iOS
    if (Platform.isIOS) return;

    // Make sure local notifications are initialized even in background isolate
    await initLocalNotifications();

    final String title =
        message.notification?.title ??
        message.data['title'] ??
        message.data['notification_title'] ??
        'New Order Assignment';
    final String body =
        message.notification?.body ??
        message.data['body'] ??
        message.data['message'] ??
        message.data['notification_body'] ??
        'You have received a new order assignment';
    final Map<String, dynamic> data = message.data;

    final String notificationChannelId =
        message.notification?.android?.channelId ??
        data['channel_id']?.toString() ??
        data['android_channel_id']?.toString() ??
        '';
    final bool shouldRingBell =
        notificationChannelId == 'high_importance_channel';

    print("🔔 Processing notification: '$title'");
    print("🔔 Notification channel: $notificationChannelId");
    print("🔔 Bell enabled: $shouldRingBell");

    final String? imageUrl =
        message.notification?.android?.imageUrl ??
        message.notification?.apple?.imageUrl;

    BigPictureStyleInformation? bigPictureStyleInformation;

    if (imageUrl != null && imageUrl.isNotEmpty) {
      final String filePath = await _downloadAndSaveImage(
        imageUrl,
        'notif_img.jpg',
      );
      bigPictureStyleInformation = BigPictureStyleInformation(
        FilePathAndroidBitmap(filePath),
        contentTitle: title,
        summaryText: body,
      );
    }

    // Default Channel
    String channelId = 'general_channel';
    String channelName = 'General';
    AndroidNotificationSound? customSound;

    // Ring the bell only for the server's high importance channel.
    if (shouldRingBell) {
      channelId = 'high_importance_channel';
      channelName = 'High Importance Notifications';
      customSound = const RawResourceAndroidNotificationSound(
        'notification_bell',
      );
    }

    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: 'Channel for $channelName',
          importance: Importance.max,
          priority: Priority.high,
          sound: customSound,
          playSound: true,
          additionalFlags: shouldRingBell
              ? Int32List.fromList([4])
              : null, // FLAG_INSISTENT loops sound until user acts
          styleInformation:
              bigPictureStyleInformation ??
              const DefaultStyleInformation(true, true),
        );

    final NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
    );

    final int notifId =
        (message.messageId ?? data['order_uu_id'] ?? data['order_id'] ?? title)
            .hashCode
            .abs();

    _flutterLocalNotificationsPlugin.show(
      notifId,
      title,
      body,
      platformDetails,
      payload: data['payload'],
    );
  }

  static void initNotificationListener() {
    /// Listen for foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Received a foreground message: ${message.notification?.title}');
      print("📩 Foreground Message: ${message.notification?.title}");
      print("📩 Message Body: ${message.notification?.body}");
      print("📩 Message Data: ${message.data}");
      // Handle the message here, e.g., show a dialog or notificatio

      // Log everything from the message
      print('📬 Full RemoteMessage payload: ${message.toMap()}');

      // Print structured logs
      print("🔔 Title: ${message.notification?.title}");
      print("📝 Body: ${message.notification?.body}");
      print("📦 Data: ${message.data}");

      // Print the image URL if present (Android or Apple)
      final String? imageUrl =
          message.notification?.android?.imageUrl ??
          message.notification?.apple?.imageUrl;
      if (imageUrl != null && imageUrl.isNotEmpty) {
        print("🖼️ Image URL: $imageUrl");
      } else {
        print("🖼️ No image URL found in notification");
      }

      // ✅ Show local notification for foreground messages
      showLocalNotification(message);

      // ✅ Emit message to stream listeners for immediate UI refresh
      _onMessageStreamController.add(message);
    });

    /// Listen for background messages
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('A new onMessageOpenedApp event was published!');
      _onMessageStreamController.add(message);

      /// Handle the message when the app is opened from a notification
    });
  }

  static Future<String> _downloadAndSaveImage(
    String url,
    String fileName,
  ) async {
    final Directory directory = await getApplicationDocumentsDirectory();
    final String filePath = '${directory.path}/$fileName';
    final http.Response response = await http.get(Uri.parse(url));
    final File file = File(filePath);
    await file.writeAsBytes(response.bodyBytes);
    return filePath;
  }
}
