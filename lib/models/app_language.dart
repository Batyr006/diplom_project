import 'package:flutter/material.dart';

// Перечисление поддерживаемых языков (RU, KK, EN) и логика их выбора.
enum AppLanguage {
  russian('ru', 'Русский'),
  kazakh('kk', 'Қазақша'),
  english('en', 'English');

  const AppLanguage(this.code, this.nativeLabel);

  final String code;
  final String nativeLabel;

  Locale get locale => Locale(code);

  T pick<T>({
    required T russian,
    required T kazakh,
    required T english,
  }) {
    switch (this) {
      case AppLanguage.russian:
        return russian;
      case AppLanguage.kazakh:
        return kazakh;
      case AppLanguage.english:
        return english;
    }
  }

  String get aiLanguageName {
    return pick(
      russian: 'Russian',
      kazakh: 'Kazakh',
      english: 'English',
    );
  }
}

AppLanguage appLanguageFromCode(String? raw) {
  switch (raw?.trim().toLowerCase()) {
    case 'kk':
      return AppLanguage.kazakh;
    case 'en':
      return AppLanguage.english;
    default:
      return AppLanguage.russian;
  }
}
