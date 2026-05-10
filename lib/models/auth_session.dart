// Модель данных пользователя. Хранит ID, email, роль и статус подтверждения почты.
class AppUser {
  const AppUser({
    required this.id,
    this.email,
    this.fullName,
    this.emailConfirmed = false,
    this.role = 'user',
  });

  final String id;
  final String? email;
  final String? fullName;
  final bool emailConfirmed;
  final String role;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: (json['id'] as String? ?? '').trim(),
      email: (json['email'] as String?)?.trim(),
      fullName: (json['full_name'] as String?)?.trim(),
      emailConfirmed: json['email_confirmed'] as bool? ?? false,
      role: (json['role'] as String? ?? 'user').trim(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'full_name': fullName,
    'email_confirmed': emailConfirmed,
    'role': role,
  };
}

// Модель сессии авторизации. Содержит токены доступа (JWT) и данные пользователя.
class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
    this.expiresIn,
    this.tokenType,
  });

  final String accessToken;
  final String refreshToken;
  final int? expiresIn;
  final String? tokenType;
  final AppUser user;

  // Создает объект сессии из JSON (access_token, refresh_token и данные пользователя).
  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      accessToken: (json['access_token'] as String? ?? '').trim(),
      refreshToken: (json['refresh_token'] as String? ?? '').trim(),
      expiresIn: json['expires_in'] as int?,
      tokenType: (json['token_type'] as String?)?.trim(),
      user: AppUser.fromJson(json['user'] as Map<String, dynamic>),
    );
  }

  AuthSession copyWith({
    String? accessToken,
    String? refreshToken,
    int? expiresIn,
    String? tokenType,
    AppUser? user,
  }) {
    return AuthSession(
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      expiresIn: expiresIn ?? this.expiresIn,
      tokenType: tokenType ?? this.tokenType,
      user: user ?? this.user,
    );
  }

  Map<String, dynamic> toJson() => {
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'expires_in': expiresIn,
    'token_type': tokenType,
    'user': user.toJson(),
  };
}
