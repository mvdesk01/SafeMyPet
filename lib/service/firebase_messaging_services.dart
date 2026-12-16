import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:pet_alert/session_manager.dart';

/// ✅ REQUIRED: TOP-LEVEL background handler (android/ios call this from outside dart, when the app is closed and message arrived android/ios wakes up tiny, hidden background worker(called headless isolates) just to perform the background task
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print("📩 Background message received: ${message.messageId}");
}

class FirebaseMessagingServices {
  static final FirebaseMessaging messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications =
  FlutterLocalNotificationsPlugin();

   // static Future<void> initFCM() async {
  //   await _setupLocalNotifications();
  //
  //   // Ask permission
  //   NotificationSettings settings = await messaging.requestPermission(
  //     alert: true,
  //     badge: true,
  //     sound: true,
  //   );
  //
  //   print("Permission granted: ${settings.authorizationStatus}");
  //
  //   // iOS APNs token debug
  //   if (Platform.isIOS) {
  //     String? apnsToken = await messaging.getAPNSToken();
  //     print("APNs Token: $apnsToken");
  //
  //   }
  //
  //   // FCM Token
  //   String? token = await messaging.getToken();
  //   print("FCM Token: $token");
  //
  //   if(token != null) SessionManager.saveFCMToken(token);
  //
  //   // Subscribe topic
  //   await messaging.subscribeToTopic("all_users");
  //
  //   // Foreground message listener
  //   FirebaseMessaging.onMessage.listen((RemoteMessage message) {
  //     print("📬 Foreground message: ${message.notification?.title}");
  //     showLocalNotification(message);
  //   });
  //
  //   // Notification tap handler
  //   FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
  //     print("📨 Notification clicked: ${message.data}");
  //   });

  // }
  static Future<void> initFCM() async {
    String? token;
    await _setupLocalNotifications();

    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    print("Permission granted: ${settings.authorizationStatus}");

    try {
      token = await messaging.getToken();
      print("FCM Token: $token");
    } catch (e) {
      print("FCM not available (likely simulator): $e");
      return;
    }
    // String? token = await messaging.getToken();

    print("FCM Token: $token");

    if (token != null) {
      await SessionManager.saveFCMToken(token);
    }

    // ⭐ CRITICAL FIX
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
      print("FCM Token refreshed: $newToken");
      await SessionManager.saveFCMToken(newToken);
    });

    await messaging.subscribeToTopic("all_users");

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      showLocalNotification(message);
    });

    // It will handle user click redirect to the specific screen, only works when app is pause in background, to open from completely terminated state need to use await FirebaseMessaging.instance.getInitialMessage()
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print("Notification clicked: ${message.data}");
    });
  }

  static Future<void> _setupLocalNotifications() async {
    const AndroidInitializationSettings androidSettings =
    AndroidInitializationSettings('@mipmap/logo');

    const DarwinInitializationSettings iosSettings =
    DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings settings =
    InitializationSettings(android: androidSettings, iOS: iosSettings);

    await _localNotifications.initialize(settings);
  }

  static Future<void> showLocalNotification(RemoteMessage message) async {
    String? imageUrl =
        message.notification?.android?.imageUrl ??
            message.data['image'];

    BigPictureStyleInformation? bigPictureStyle;

    if (imageUrl != null && imageUrl.isNotEmpty) {
      try {
        final httpClient = HttpClient();
        final request = await httpClient.getUrl(Uri.parse(imageUrl));
        final response = await request.close();
        final bytes = await consolidateHttpClientResponseBytes(response);

        final tempDir = await Directory.systemTemp.createTemp();
        final filePath = '${tempDir.path}/notification.jpg';
        final file = File(filePath);
        await file.writeAsBytes(bytes);

        bigPictureStyle = BigPictureStyleInformation(
          FilePathAndroidBitmap(filePath),
          contentTitle: message.notification?.title,
          summaryText: message.notification?.body,
        );
      } catch (e) {
        print("❌ Image download failed: $e");
      }
    }

    final AndroidNotificationDetails androidDetails =
    AndroidNotificationDetails(
      'default_channel',
      'Default Notifications',
      importance: Importance.max,
      priority: Priority.high,
      styleInformation: bigPictureStyle,
      playSound: true,
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final NotificationDetails details =
    NotificationDetails(android: androidDetails, iOS: iosDetails);

    await _localNotifications.show(
      message.hashCode,
      message.notification?.title ?? "Notification",
      message.notification?.body ?? "",
      details,
    );
  }
}