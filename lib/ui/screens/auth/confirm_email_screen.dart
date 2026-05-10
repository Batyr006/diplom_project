import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../controllers/auth/auth_controller.dart';
import '../../../controllers/settings/settings_controller.dart';
import '../../../routes/routes.dart';
import '../../../services/auth/auth_error_formatter.dart';
import '../../theme/app_theme.dart';
import '../../widgets/auth/auth_form_widgets.dart';
import 'auth_shell.dart';

// Экран подтверждения email. Показывается после регистрации, если требуется верификация почты.
class ConfirmEmailScreen extends StatefulWidget {
  const ConfirmEmailScreen({super.key, required this.email});

  final String email;

  @override
  State<ConfirmEmailScreen> createState() => _ConfirmEmailScreenState();
}

class _ConfirmEmailScreenState extends State<ConfirmEmailScreen> {
  // Отправляет запрос на повторную отправку письма с кодом подтверждения.
  Future<void> _resendEmail() async {
    if (widget.email.trim().isEmpty) return;

    final settings = context.read<SettingsController>();
    final language = settings.language;

    try {
      await AuthController.instance.resendConfirmationEmail(
        email: widget.email.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            language.pick(
              russian:
                  'Письмо отправлено повторно. Проверьте входящие и папку Спам.',
              kazakh:
                  'Хат қайта жіберілді. Кіріс жәшігін және Спам бумасын тексеріңіз.',
              english:
                  'The email was sent again. Check your inbox and spam folder.',
            ),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      final friendly = formatAuthError(error.toString(), language);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendly)));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Собирает интерфейс с инструкциями для пользователя.
    final auth = AuthController.instance;
    final settings = context.watch<SettingsController>();
    final language = settings.language;

    return AnimatedBuilder(
      animation: auth,
      builder: (context, _) {
        return AuthShell(
          title: language.pick(
            russian: 'Проверьте почту',
            kazakh: 'Поштаңызды тексеріңіз',
            english: 'Check your email',
          ),
          subtitle: language.pick(
            russian:
                'Мы отправили письмо для подтверждения регистрации. После подтверждения войдите в приложение.',
            kazakh:
                'Тіркелуді растау үшін хат жіберілді. Растағаннан кейін қолданбаға кіріңіз.',
            english:
                'We sent a confirmation email. After confirming it, sign in to the app.',
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: AppTheme.brandGradient,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.mark_email_read_outlined,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      language.pick(
                        russian: 'Письмо отправлено на адрес',
                        kazakh: 'Хат мына мекенжайға жіберілді',
                        english: 'We sent the email to',
                      ),
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      widget.email.trim().isEmpty
                          ? language.pick(
                              russian: 'Ваш email',
                              kazakh: 'Сіздің email',
                              english: 'Your email',
                            )
                          : widget.email.trim(),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      language.pick(
                        russian:
                            'Если письма нет через 1-2 минуты, проверьте папку Спам или отправьте его повторно.',
                        kazakh:
                            'Хат 1-2 минутта келмесе, Спам бумасын тексеріңіз немесе қайта жіберіңіз.',
                        english:
                            'If the email does not arrive within 1-2 minutes, check spam or send it again.',
                      ),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              AuthGradientButton(
                label: language.pick(
                  russian: 'Отправить письмо еще раз',
                  kazakh: 'Хатты қайта жіберу',
                  english: 'Send again',
                ),
                isLoading: auth.isLoading,
                onPressed: auth.isLoading || widget.email.trim().isEmpty
                    ? null
                    : _resendEmail,
              ),
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: auth.isLoading
                    ? null
                    : () => context.go(Routes.login),
                child: Text(
                  language.pick(
                    russian: 'Перейти ко входу',
                    kazakh: 'Кіру бетіне өту',
                    english: 'Go to sign in',
                  ),
                ),
              ),
              const SizedBox(height: 18),
              AuthFooterLink(
                leadingText: language.pick(
                  russian: 'Указали неверный email? ',
                  kazakh: 'Email қате ме? ',
                  english: 'Wrong email? ',
                ),
                actionText: language.pick(
                  russian: 'Назад к регистрации',
                  kazakh: 'Тіркелуге оралу',
                  english: 'Back to sign up',
                ),
                onTap: auth.isLoading
                    ? null
                    : () => context.go(Routes.register),
              ),
            ],
          ),
        );
      },
    );
  }
}
