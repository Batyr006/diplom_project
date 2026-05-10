// Кастомное исключение для ошибок, возникающих в процессе регистрации или входа.
class AuthFlowException implements Exception {
  const AuthFlowException(this.message);

  final String message;

  @override
  String toString() => message;
}
