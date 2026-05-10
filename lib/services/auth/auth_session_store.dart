import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../models/auth_session.dart';

// Синглтон-хранилище сессии. Управляет сохранением JWT-токенов в SharedPreferences.
class AuthSessionStore {
  AuthSessionStore._();

  static final AuthSessionStore instance = AuthSessionStore._();

  static const _sessionKey = 'auth.session';

  AuthSession? _currentSession;

  AuthSession? get currentSession => _currentSession;
  AppUser? get currentUser => _currentSession?.user;
  String? get accessToken => _currentSession?.accessToken;
  String? get refreshToken => _currentSession?.refreshToken;
  bool get isAuthenticated =>
      _currentSession != null &&
      _currentSession!.accessToken.trim().isNotEmpty &&
      _currentSession!.user.id.trim().isNotEmpty;

  // Загружает сохраненную сессию из локального хранилища при запуске приложения.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw == null || raw.trim().isEmpty) {
      _currentSession = null;
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final session = AuthSession.fromJson(decoded);
        if (session.accessToken.isNotEmpty &&
            session.refreshToken.isNotEmpty &&
            session.user.id.isNotEmpty) {
          _currentSession = session;
          return;
        }
      }
    } catch (_) {
      // Ignore malformed cached data and clear it below.
    }

    _currentSession = null;
    await prefs.remove(_sessionKey);
  }

  // Сохраняет новую сессию (после входа или обновления токена).
  Future<void> save(AuthSession session) async {
    _currentSession = session;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
  }

  // Удаляет сессию из памяти и локального хранилища (выход из системы).
  Future<void> clear() async {
    _currentSession = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }
}
