import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/app_language.dart';
import '../../models/app_settings.dart';
import '../api/backend_api_service.dart';
import '../auth/auth_session_store.dart';

// Сервис для управления настройками приложения (язык, тема, уведомления).
class SettingsService {
  static const _languageKey = 'settings.language';
  static const _themeModeKey = 'settings.theme_mode';
  static const _notificationsKey = 'settings.notifications_enabled';

  final BackendApiService _api = const BackendApiService();

  // Загружает настройки из локального хранилища и синхронизирует с сервером.
  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    var settings = AppSettings(
      language: appLanguageFromCode(
        prefs.getString(_namespacedKey(_languageKey)),
      ),
      themeMode: _themeModeFromCode(
        prefs.getString(_namespacedKey(_themeModeKey)),
      ),
      notificationsEnabled:
          prefs.getBool(_namespacedKey(_notificationsKey)) ?? true,
    );

    if (!AuthSessionStore.instance.isAuthenticated) return settings;

    try {
      final response = await _api.getJson('/settings');
      settings = AppSettings(
        language: appLanguageFromCode(
          response['language_code'] as String? ?? settings.language.code,
        ),
        themeMode: _themeModeFromCode(
          response['theme_mode'] as String? ??
              _themeModeToCode(settings.themeMode),
        ),
        notificationsEnabled:
            response['notifications_enabled'] as bool? ??
            settings.notificationsEnabled,
      );
      await _saveLocalSettings(settings);
    } catch (_) {
      // Fall back to local settings if remote sync is unavailable.
    }

    return settings;
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _saveLocalSettings(settings);

    if (!AuthSessionStore.instance.isAuthenticated) return;

    try {
      await _api.patchJson('/settings', {
        'language_code': settings.language.code,
        'theme_mode': _themeModeToCode(settings.themeMode),
        'notifications_enabled': settings.notificationsEnabled,
      });
    } catch (_) {
      // Keep local settings even if remote sync fails.
    }
  }

  Future<void> _saveLocalSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_namespacedKey(_languageKey), settings.language.code);
    await prefs.setString(
      _namespacedKey(_themeModeKey),
      _themeModeToCode(settings.themeMode),
    );
    await prefs.setBool(
      _namespacedKey(_notificationsKey),
      settings.notificationsEnabled,
    );
  }

  String _namespacedKey(String baseKey) {
    final userId = AuthSessionStore.instance.currentUser?.id ?? 'guest';
    return '$baseKey.$userId';
  }

  ThemeMode _themeModeFromCode(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  String _themeModeToCode(ThemeMode themeMode) {
    switch (themeMode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }
}
