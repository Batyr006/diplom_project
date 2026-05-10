import 'package:flutter/foundation.dart';

import '../../models/auth_session.dart';
import '../../config/app_secrets.dart';
import '../../services/auth/auth_service.dart';
import '../../services/push_notification_service.dart';

// Контроллер авторизации. Управляет состоянием входа пользователя и сессией.
class AuthController extends ChangeNotifier {
  AuthController._();
  static final AuthController instance = AuthController._();

  final AuthService _authService = AuthService();

  bool _isReady = false;
  bool _isLoading = false;
  bool _isPasswordRecovery = false;
  AuthSession? _session;
  String? _error;

  bool get isReady => _isReady;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _session != null;
  bool get isPasswordRecovery => _isPasswordRecovery;
  AuthSession? get session => _session;
  AppUser? get user => _session?.user;
  String? get error => _error;

  // Инициализация при старте: проверяет, авторизован ли пользователь
  Future<void> init() async {
    _session = await _authService.restoreSession();
    _isReady = true;
    notifyListeners();
  }

  // Обработка входа: включает индикатор загрузки UI и вызывает AuthService
  // Функция входа в аккаунт (Login). Принимает email и пароль, сохраняет токены.
  Future<void> signIn({required String email, required String password}) async {
    _setLoading(true);
    _error = null;

    try {
      _session = await _authService.signIn(email: email, password: password);
      _isPasswordRecovery = false;
      await _registerPushToken();
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Регистрация нового пользователя. Обращается к AuthService и сохраняет сессию.
  Future<bool> signUp({
    required String email,
    required String password,
    String? fullName,
    String? languageCode,
  }) async {
    _setLoading(true);
    _error = null;

    try {
      _session = await _authService.signUp(
        email: email,
        password: password,
        fullName: fullName,
        languageCode: languageCode,
      );
      _isPasswordRecovery = false;
      if (_session != null) {
        await _registerPushToken();
      }
      return _session != null;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Функция выхода из аккаунта (Logout). Очищает локальные данные и токены.
  Future<void> signOut() async {
    _setLoading(true);
    _error = null;
    try {
      await _authService.signOut();
      _session = null;
      _isPasswordRecovery = false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> resendConfirmationEmail({required String email}) async {
    _setLoading(true);
    _error = null;

    try {
      await _authService.resendConfirmationEmail(email: email);
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> sendPasswordResetEmail({required String email}) async {
    _setLoading(true);
    _error = null;

    try {
      await _authService.sendPasswordResetEmail(email: email);
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updatePassword({required String password}) async {
    _setLoading(true);
    _error = null;

    try {
      await _authService.updatePassword(password: password);
      _session = await _authService.restoreSession();
      _isPasswordRecovery = false;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> cancelPasswordRecovery() async {
    _isPasswordRecovery = false;
    notifyListeners();
  }

  // Обработка внешних ссылок (Deep Links), например, при сбросе пароля из письма
  void handleDeepLink(Uri uri) {
    debugPrint('AuthController handling deep link: $uri');

    final fragment = uri.fragment;
    final params = Uri.splitQueryString(fragment);
    
    final accessToken = params['access_token'] ?? uri.queryParameters['access_token'];
    final type = params['type'] ?? uri.queryParameters['type'];
    
    final isRecovery = type == 'recovery' || 
                       fragment.contains('type=recovery') ||
                       uri.path.contains('reset-password');

    if (isRecovery) {
      if (accessToken != null && accessToken.isNotEmpty) {
        _authService.setSessionFromToken(accessToken);
      }
      _isPasswordRecovery = true;
      notifyListeners();
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<void> _registerPushToken() async {
    try {
      final pushService = PushNotificationService(
        baseUrl: '${AppSecrets.backendBaseUrl}${AppSecrets.backendApiPrefix}',
      );
      await pushService.registerCurrentToken();
      await pushService.syncPendingToken();
    } catch (_) {
      // Push registration must not block login.
    }
  }
}
