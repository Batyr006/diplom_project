import 'package:flutter/material.dart';
import 'app.dart';
import 'controllers/auth/auth_controller.dart';
import 'services/push_notification_service.dart';
import 'services/auth/deep_link_service.dart';
import 'config/app_secrets.dart';

// Точка входа в мобильное приложение (старт программы)
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await AuthController.instance.init();

  // Initialize deep links
  DeepLinkService.instance.init();

  // Initialize push notifications
  final pushService = PushNotificationService(
    baseUrl: '${AppSecrets.backendBaseUrl}${AppSecrets.backendApiPrefix}',
  );
  await pushService.initialize();

  runApp(const MyApp());
}
