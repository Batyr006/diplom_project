import 'package:flutter/material.dart';

import 'app_language.dart';

// Класс настроек приложения: выбранный язык, тема оформления и статус уведомлений.
class AppSettings {
  final AppLanguage language;
  final ThemeMode themeMode;
  final bool notificationsEnabled;

  const AppSettings({
    required this.language,
    required this.themeMode,
    required this.notificationsEnabled,
  });

  const AppSettings.defaults()
    : language = AppLanguage.russian,
      themeMode = ThemeMode.system,
      notificationsEnabled = true;

  AppSettings copyWith({
    AppLanguage? language,
    ThemeMode? themeMode,
    bool? notificationsEnabled,
  }) {
    return AppSettings(
      language: language ?? this.language,
      themeMode: themeMode ?? this.themeMode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    );
  }
}
