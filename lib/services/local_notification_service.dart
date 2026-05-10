import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Service for showing local notifications when the app is in the foreground.
/// Works like WhatsApp — shows a notification banner with sound even when
/// the app is open.
// Сервис для отображения локальных уведомлений (баннеров) при работе приложения.
class LocalNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService instance = LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  /// The Android notification channel ID used for push notifications.
  static const String _channelId = 'my_app_push_channel';
  static const String _channelName = 'Уведомления';
  static const String _channelDescription =
      'Push-уведомления приложения (напоминания, обновления)';

  /// Initialize the local notification plugin.
  /// Call this once at app startup, after [WidgetsFlutterBinding.ensureInitialized].
  // Настройка плагина уведомлений для Android и iOS.
  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher', // Use the app launcher icon
    );

    const darwinSettings = DarwinInitializationSettings(
      requestSoundPermission: true,
      requestBadgePermission: true,
      requestAlertPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Create a high-importance notification channel on Android
    // This ensures the notification makes a sound and shows a heads-up banner
    if (Platform.isAndroid) {
      await _createAndroidChannel();
    }

    _initialized = true;
    debugPrint('LocalNotificationService initialized');
  }

  Future<void> _createAndroidChannel() async {
    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
      showBadge: true,
    );

    final androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(channel);
    }
  }

  /// Show a notification from a push message (when app is in foreground).
  /// This mimics the WhatsApp behavior — sound + banner even when app is open.
  // Показывает всплывающее уведомление (вызывается при получении Push-сообщения).
  Future<void> showPushNotification({
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    if (!_initialized) {
      debugPrint('LocalNotificationService not initialized, skipping notification');
      return;
    }

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      showWhen: true,
      // Use default system notification sound
      // For a custom sound, place an .mp3 in android/app/src/main/res/raw/
      // and use: sound: RawResourceAndroidNotificationSound('notification_sound'),
    );

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );

    // Use hashCode of title+body+timestamp as unique notification ID
    final id = '${title}_${body}_${DateTime.now().millisecondsSinceEpoch}'
        .hashCode
        .abs() % 2147483647;

    await _plugin.show(id, title, body, details, payload: data?.toString());
  }

  void _onNotificationTapped(NotificationResponse response) {
    debugPrint(
        'Notification tapped: ${response.payload}');
    // In a real app, you could navigate to a specific screen based on payload
  }
}
