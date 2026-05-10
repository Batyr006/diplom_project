import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../models/app_language.dart';
import '../../models/app_settings.dart';
import '../../services/settings/settings_service.dart';
import '../../ui/text/app_strings.dart';

// Контроллер настроек. Отвечает за смену языка, темы (темная/светлая) и статус уведомлений.
class SettingsController extends ChangeNotifier {
  SettingsController({
    SettingsService? service,
    AppSettings initialSettings = const AppSettings.defaults(),
    bool isReady = false,
  }) : _service = service ?? SettingsService(),
       _settings = initialSettings,
       _isReady = isReady;

  final SettingsService _service;

  AppSettings _settings;
  bool _isReady;

  AppSettings get settings => _settings;
  bool get isReady => _isReady;
  AppLanguage get language => _settings.language;
  ThemeMode get themeMode => _settings.themeMode;
  bool get notificationsEnabled => _settings.notificationsEnabled;
  Locale get locale => language.locale;
  AppStrings get strings => AppStrings(language);

  Future<void> load() async {
    _settings = await _service.loadSettings();
    _isReady = true;
    notifyListeners();
  }

  Future<void> updateLanguage(AppLanguage value) async {
    _settings = _settings.copyWith(language: value);
    notifyListeners();
    await _service.saveSettings(_settings);
  }

  Future<void> updateThemeMode(ThemeMode value) async {
    _settings = _settings.copyWith(themeMode: value);
    notifyListeners();
    await _service.saveSettings(_settings);
  }

  Future<void> updateNotifications(bool value) async {
    if (value) {
      final status = await Permission.notification.request();
      if (!status.isGranted) {
        _settings = _settings.copyWith(notificationsEnabled: false);
        notifyListeners();
        await _service.saveSettings(_settings);
        return;
      }
    }

    _settings = _settings.copyWith(notificationsEnabled: value);
    notifyListeners();
    await _service.saveSettings(_settings);
  }
}
