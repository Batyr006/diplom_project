import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../controllers/auth/auth_controller.dart';
import '../../../controllers/settings/settings_controller.dart';
import '../../../routes/routes.dart';
import '../../../services/auth/auth_error_formatter.dart';
import '../../../services/auth/auth_flow_exception.dart';
import '../../widgets/auth/auth_form_widgets.dart';
import 'auth_shell.dart';

// Экран восстановления пароля. Позволяет пользователю ввести свой email для получения ссылки сброса.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  // Проверяет форму и отправляет запрос на сброс пароля.
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final language = context.read<SettingsController>().language;
    try {
      await AuthController.instance.sendPasswordResetEmail(
        email: _emailCtrl.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            language.pick(
              russian:
                  'Ссылка для сброса пароля отправлена. Откройте письмо на этом устройстве.',
              kazakh:
                  'Құпиясөзді қалпына келтіру сілтемесі жіберілді. Хатты осы құрылғыда ашыңыз.',
              english:
                  'Password reset link sent. Open the email on this device.',
            ),
          ),
        ),
      );
      context.go(Routes.login);
    } on AuthFlowException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError(
        language.pick(
          russian: 'Не удалось отправить письмо для сброса: $e',
          kazakh: 'Қалпына келтіру хатын жіберу мүмкін болмады: $e',
          english: 'Could not send the reset email: $e',
        ),
      );
    }
  }

  // Показывает ошибку пользователю в удобном формате.
  void _showError(String msg) {
    if (!mounted) return;
    final language = context.read<SettingsController>().language;
    final friendly = formatAuthError(msg, language);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(friendly)),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Отображает форму ввода email.
    final auth = AuthController.instance;
    final settings = context.watch<SettingsController>();
    final language = settings.language;
    final t = settings.strings;

    return AnimatedBuilder(
      animation: auth,
      builder: (context, _) {
        return AuthShell(
          title: language.pick(
            russian: 'Восстановление пароля',
            kazakh: 'Құпиясөзді қалпына келтіру',
            english: 'Password recovery',
          ),
          subtitle: language.pick(
            russian: 'Введите email для получения ссылки на сброс пароля',
            kazakh: 'Құпиясөзді қалпына келтіру сілтемесін алу үшін email енгізіңіз',
            english: 'Enter your email to receive the reset link',
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AuthTextField(
                  controller: _emailCtrl,
                  label: t['email'],
                  hint: 'student@example.com',
                  icon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    final email = (value ?? '').trim();
                    if (email.isEmpty) {
                      return language.pick(
                        russian: 'Введите email',
                        kazakh: 'Email енгізіңіз',
                        english: 'Enter your email',
                      );
                    }
                    if (!email.contains('@')) {
                      return language.pick(
                        russian: 'Некорректный email',
                        kazakh: 'Email қате енгізілген',
                        english: 'Invalid email',
                      );
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                AuthGradientButton(
                  label: language.pick(
                    russian: 'Отправить ссылку',
                    kazakh: 'Сілтемені жіберу',
                    english: 'Send link',
                  ),
                  isLoading: auth.isLoading,
                  onPressed: auth.isLoading ? null : _submit,
                ),
                const SizedBox(height: 20),
                Center(
                  child: TextButton.icon(
                    onPressed: auth.isLoading ? null : () => context.go(Routes.login),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: Text(
                      language.pick(
                        russian: 'Назад ко входу',
                        kazakh: 'Кіруге оралу',
                        english: 'Back to login',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
