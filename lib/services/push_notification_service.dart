import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'auth/auth_session_store.dart';
import 'local_notification_service.dart';

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('Handling a background message: ${message.messageId}');
}

class PushNotificationService {
  final String baseUrl;

  PushNotificationService({required this.baseUrl});

  Future<void> initialize() async {
    try {
      await Firebase.initializeApp();
      final fcm = FirebaseMessaging.instance;

      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );

      // Initialize local notifications for foreground display
      await LocalNotificationService.instance.initialize();

      // Request permissions
      NotificationSettings settings = await fcm.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        debugPrint('User granted permission');
      } else if (settings.authorizationStatus ==
          AuthorizationStatus.provisional) {
        debugPrint('User granted provisional permission');
      } else {
        debugPrint('User declined or has not accepted permission');
        return; // Don't proceed if no permission
      }

      // Get token
      await registerCurrentToken();

      // Listen for token refreshes
      fcm.onTokenRefresh.listen((newToken) {
        saveTokenToServer(newToken);
      });

      // Handle foreground messages — show local notification with sound!
      // This is the WhatsApp-like behavior: notification appears even when
      // the app is in the foreground with sound and vibration.
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('Got a message whilst in the foreground!');
        debugPrint('Message data: ${message.data}');

        if (message.notification != null) {
          debugPrint(
            'Message also contained a notification: ${message.notification}',
          );
          // Show local notification with sound (like WhatsApp)
          LocalNotificationService.instance.showPushNotification(
            title: message.notification!.title ?? 'Уведомление',
            body: message.notification!.body ?? '',
            data: message.data,
          );
        }
      });
    } catch (e) {
      debugPrint('Failed to initialize push notifications: $e');
    }
  }

  Future<void> registerCurrentToken() async {
    final token = await FirebaseMessaging.instance.getToken();
    if (token != null) {
      await saveTokenToServer(token);
    }
  }

  Future<void> saveTokenToServer(String fcmToken) async {
    debugPrint('FCM Token: $fcmToken');
    final accessToken = AuthSessionStore.instance.accessToken;

    if (accessToken == null || accessToken.trim().isEmpty) {
      return; // Wait until user is logged in
    }

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/profile/device-token'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${accessToken.trim()}',
        },
        body: jsonEncode({'fcm_token': fcmToken, 'platform': _platformName}),
      );

      if (response.statusCode == 200) {
        debugPrint('FCM token successfully registered on backend');
      } else {
        debugPrint('Failed to register FCM token: ${response.body}');
      }
    } catch (e) {
      debugPrint('Error sending FCM token to backend: $e');
    }
  }

  String get _platformName {
    if (kIsWeb) return 'web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      case TargetPlatform.macOS:
        return 'macos';
      case TargetPlatform.windows:
        return 'windows';
      case TargetPlatform.linux:
        return 'linux';
      case TargetPlatform.fuchsia:
        return 'fuchsia';
    }
  }
}
