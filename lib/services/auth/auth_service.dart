import '../../models/auth_session.dart';
import '../api/backend_api_service.dart';
import 'auth_flow_exception.dart';
import 'auth_session_store.dart';

// Сервис авторизации. Работает напрямую с Firebase Auth или вашим сервером для управления сессией.
class AuthService {
  AuthService();

  final BackendApiService _api = const BackendApiService();
  final AuthSessionStore _store = AuthSessionStore.instance;

  AuthSession? get currentSession => _store.currentSession;
  AppUser? get currentUser => _store.currentUser;

  // Пытается восстановить сессию при входе в приложение (загружает токен из локального хранилища)
  // Пытается восстановить сессию (токены) из защищенного хранилища телефона при старте приложения.
  Future<AuthSession?> restoreSession() async {
    await _store.load();
    final session = _store.currentSession;
    if (session == null) {
      return null;
    }

    try {
      final user = await getCurrentUser();
      final refreshed = session.copyWith(user: user);
      await _store.save(refreshed);
      return refreshed;
    } catch (_) {
      if ((session.refreshToken).trim().isEmpty) {
        await _store.clear();
        return null;
      }

      try {
        final refreshed = await refreshSession(refreshToken: session.refreshToken);
        return refreshed;
      } catch (_) {
        await _store.clear();
        return null;
      }
    }
  }


  // Регистрация нового пользователя. Обращается к эндпоинту бэкенда /auth/register.
  Future<AuthSession?> signUp({
    required String email,
    required String password,
    String? fullName,
    String? languageCode,
  }) async {
    final decoded = await _api.postJson('/auth/register', {
      'email': email.trim(),
      'password': password,
      'full_name': fullName?.trim(),
      'language_code': languageCode?.trim(),
    }, includeAuth: false);

    final requiresEmailConfirmation =
        decoded['requires_email_confirmation'] as bool? ?? false;
        
    // Если требуется подтверждение или токены отсутствуют (что нормально для первого шага)
    if (requiresEmailConfirmation || (decoded['access_token'] == null)) {
      await _store.clear();
      return null;
    }

    return _persistSessionResponse(decoded);
  }


  Future<AppUser> getCurrentUser() async {
    final decoded = await _api.getJson('/auth/me');
    return AppUser.fromJson(decoded);
  }

  // Выход из системы. Сообщает бэкенду и удаляет локальные данные пользователя.
  Future<void> signOut() async {
    try {
      if (_store.isAuthenticated) {
        await _api.postJson('/auth/logout', const {}, allowEmptyResponse: true);
      }
    } catch (_) {
      // Always clear local session even if backend sign out fails.
    } finally {
      await _store.clear();
    }
  }

  Future<void> resendConfirmationEmail({required String email}) async {
    await _api.postJson('/auth/resend-confirmation', {
      'email': email.trim(),
    }, includeAuth: false);
  }

  Future<void> sendPasswordResetEmail({required String email}) async {
    await _api.postJson('/auth/forgot-password', {
      'email': email.trim(),
    }, includeAuth: false);
  }

  Future<void> updatePassword({required String password}) async {
    if (!_store.isAuthenticated) {
      throw const AuthFlowException(
        'No active session. Sign in before updating the password.',
      );
    }

    await _api.postJson('/auth/update-password', {
      'password': password,
    });
  }

  Future<AuthSession?> _persistSessionResponse(Map<String, dynamic> decoded) async {
    final accessToken = (decoded['access_token'] as String?)?.trim() ?? '';
    final refreshToken = (decoded['refresh_token'] as String?)?.trim() ?? '';

    if (accessToken.isEmpty || refreshToken.isEmpty) {
      return null;
    }

    final session = AuthSession.fromJson(decoded);
    if (!session.user.emailConfirmed) {
      return null;
    }

    await _store.save(session);
    return session;
  }

  // Авторизация пользователя (Вход). Обращается к эндпоинту /auth/login.
  // Функция входа. Проверяет данные пользователя и возвращает объект сессии.
  Future<AuthSession?> signIn({required String email, required String password}) async {
    final decoded = await _api.postJson('/auth/login', {
      'email': email.trim(),
      'password': password,
    }, includeAuth: false);

    final session = await _persistSessionResponse(decoded);
    if (session == null) {
      throw const AuthFlowException('Please confirm your email before signing in.');
    }
    return session;
  }

  void setSessionFromToken(String token) {
    // Create a temporary session so we can call authenticated endpoints (like update-password)
    final session = AuthSession(
      accessToken: token,
      refreshToken: '', // Not provided in recovery fragment usually
      expiresIn: 3600,
      tokenType: 'bearer',
      user: const AppUser(id: 'recovery-temp', email: '', emailConfirmed: true),
    );
    _store.save(session);
  }

  Future<AuthSession> refreshSession({required String refreshToken}) async {
    final decoded = await _api.postJson('/auth/refresh', {
      'refresh_token': refreshToken.trim(),
    }, includeAuth: false);

    final session = await _persistSessionResponse(decoded);
    if (session == null) {
      throw const AuthFlowException('Session expired or invalid.');
    }
    return session;
  }
}
