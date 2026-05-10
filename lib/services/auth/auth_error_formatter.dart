import 'dart:convert';

import '../../models/app_language.dart';

// Преобразует технические сообщения об ошибках от Supabase в понятные тексты на выбранном языке.
String formatAuthError(String rawMessage, AppLanguage language) {
  final normalized = _extractMessage(rawMessage).trim();
  final lower = normalized.toLowerCase();

  // Ошибка отправки письма (обычно проблема SMTP на бэкенде)
  if (lower.contains('error sending confirmation email') || 
      lower.contains('supabase could not send')) {
    return language.pick(
      russian: 'Ошибка отправки письма. Пожалуйста, обратитесь в поддержку или попробуйте позже.',
      kazakh: 'Хат жіберу қатесі. Қолдау қызметіне хабарласыңыз немесе кейінірек қайталап көріңіз.',
      english: 'Error sending email. Please contact support or try again later.',
    );
  }

  // Нужно подтвердить почту
  if (lower.contains('confirm your email') ||
      lower.contains('email not confirmed') ||
      lower.contains('authenticated session')) {
    return language.pick(
      russian: 'Пожалуйста, подтвердите ваш email перед входом.',
      kazakh: 'Кіру алдында email-іңізді растаңыз.',
      english: 'Please confirm your email before signing in.',
    );
  }

  // Неверный логин или пароль
  if (lower.contains('invalid login credentials') || 
      lower.contains('invalid credentials') ||
      lower.contains('incorrect email or password')) {
    return language.pick(
      russian: 'Неверный email или пароль.',
      kazakh: 'Email немесе құпиясөз қате.',
      english: 'Incorrect email or password.',
    );
  }

  // Почта уже занята
  if (lower.contains('user already registered') || 
      lower.contains('already exists') ||
      lower.contains('email already in use') ||
      lower.contains('email already registered') ||
      lower.contains('already registered')) {
    return language.pick(
      russian: 'Этот email уже зарегистрирован. Войдите или восстановите пароль.',
      kazakh: 'Бұл email бұрыннан тіркелген. Кіріңіз немесе құпиясөзді қалпына келтіріңіз.',
      english: 'This email is already registered. Sign in or reset your password.',
    );
  }

  // Короткий пароль
  if (lower.contains('password should be at least')) {
    return language.pick(
      russian: 'Пароль должен быть не менее 6 символов.',
      kazakh: 'Құпиясөз кемінде 6 таңбадан тұруы керек.',
      english: 'Password should be at least 6 characters.',
    );
  }

  // Ошибки сервера (500)
  if (lower.contains('сервер временно недоступен') || 
      lower.contains('500') || 
      lower.contains('internal server error')) {
    return language.pick(
      russian: 'Сервер временно недоступен. Мы уже чиним его.',
      kazakh: 'Сервер уақытша қолжетімсіз. Біз оны жөндеп жатырмыз.',
      english: 'Server is temporarily unavailable. We are fixing it.',
    );
  }

  // Таймаут или сеть
  if (lower.contains('timeout') || lower.contains('timed out') || lower.contains('socketexception')) {
    return language.pick(
      russian: 'Проблема с интернетом. Проверьте соединение.',
      kazakh: 'Интернетпен қиындық туындады. Қосылымды тексеріңіз.',
      english: 'Network problem. Please check your connection.',
    );
  }

  return normalized;
}

String _extractMessage(String rawMessage) {
  var trimmed = rawMessage.trim();
  const prefixes = ['Exception: ', 'AuthFlowException: '];
  for (final prefix in prefixes) {
    if (trimmed.startsWith(prefix)) {
      trimmed = trimmed.substring(prefix.length).trim();
      break;
    }
  }
  if (!trimmed.startsWith('{')) return trimmed;

  try {
    final decoded = jsonDecode(trimmed);
    if (decoded is Map<String, dynamic>) {
      final message = decoded['message'] ?? decoded['detail'];
      if (message is String && message.trim().isNotEmpty) {
        return message;
      }
    }
  } catch (_) {
    return trimmed;
  }

  return trimmed;
}
