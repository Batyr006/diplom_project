// Конфигурация URL-адресов для авторизации и подтверждения почты.
class AuthConfig {
  static const String emailRedirectUrl = 'http://127.0.0.1:8000/auth/callback';
  static const String passwordResetRedirectUrl = emailRedirectUrl;
}
