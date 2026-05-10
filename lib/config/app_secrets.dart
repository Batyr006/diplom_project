import 'package:flutter/foundation.dart';

// Файл с секретами и настройками подключения. Определяет URL бэкенда в зависимости от платформы.
class AppSecrets {
  AppSecrets._();

  static const _backendBaseUrlOverride = String.fromEnvironment(
    'BACKEND_BASE_URL',
  );

  static String get backendBaseUrl {
    if (_backendBaseUrlOverride.isNotEmpty) {
      return _backendBaseUrlOverride;
    }

    if (kIsWeb) {
      return 'http://127.0.0.1:8000';
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:8000';
      default:
        return 'http://127.0.0.1:8000';
    }
  }

  static const backendApiPrefix = '/api/v1';
}
