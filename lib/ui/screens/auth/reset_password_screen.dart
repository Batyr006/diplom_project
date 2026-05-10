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

// Экран установки нового пароля. Пользователь попадает сюда через Deep Link из письма.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  // Проверяет валидность полей и обновляет пароль в Supabase.
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final language = context.read<SettingsController>().language;
    try {
      await AuthController.instance.updatePassword(
        password: _passwordCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            language.pick(
              russian: 'Пароль обновлён. Теперь можно продолжить работу.',
              kazakh: 'Құпиясөз жаңартылды. Енді жұмысты жалғастыруға болады.',
              english: 'Password updated. You can continue now.',
            ),
          ),
        ),
      );
      context.go(Routes.subjects);
    } on AuthFlowException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError(
        language.pick(
          russian: 'Не удалось обновить пароль: $e',
          kazakh: 'Құпиясөзді жаңарту мүмкін болмады: $e',
          english: 'Could not update the password: $e',
        ),
      );
    }
  }

  // Выходит из процесса восстановления и возвращает на экран входа.
  Future<void> _cancel() async {
    await AuthController.instance.cancelPasswordRecovery();
    if (!mounted) return;
    context.go(Routes.login);
  }

  void _showError(String msg) {
    if (!mounted) return;
    final language = context.read<SettingsController>().language;
    final friendly = formatAuthError(msg, language);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(friendly)));
  }

  @override
  Widget build(BuildContext context) {
    // Отображает форму сброса пароля (пароль и подтверждение).
    final auth = AuthController.instance;
    final language = context.watch<SettingsController>().language;

    return AnimatedBuilder(
      animation: auth,
      builder: (context, _) {
        return AuthShell(
          title: language.pick(
            russian: 'Новый пароль',
            kazakh: 'Жаңа құпиясөз',
            english: 'Create new password',
          ),
          subtitle: language.pick(
            russian: 'Откройте письмо и задайте новый пароль для аккаунта',
            kazakh: 'Хатты ашып, аккаунтқа жаңа құпиясөз орнатыңыз',
            english: 'Open the email and set a new password for your account',
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AuthTextField(
                  controller: _passwordCtrl,
                  label: language.pick(
                    russian: 'Новый пароль',
                    kazakh: 'Жаңа құпиясөз',
                    english: 'New password',
                  ),
                  hint: '********',
                  icon: Icons.lock_reset_rounded,
                  obscureText: _obscurePassword,
                  suffixIcon: IconButton(
                    onPressed: () => setState(
                      () => _obscurePassword = !_obscurePassword,
                    ),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                  validator: (value) {
                    if ((value ?? '').isEmpty) {
                      return language.pick(
                        russian: 'Введите новый пароль',
                        kazakh: 'Жаңа құпиясөзді енгізіңіз',
                        english: 'Enter a new password',
                      );
                    }
                    if ((value ?? '').length < 6) {
                      return language.pick(
                        russian: 'Минимум 6 символов',
                        kazakh: 'Кемінде 6 таңба',
                        english: 'Minimum 6 characters',
                      );
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                AuthTextField(
                  controller: _confirmCtrl,
                  label: language.pick(
                    russian: 'Повторите пароль',
                    kazakh: 'Құпиясөзді қайталаңыз',
                    english: 'Confirm password',
                  ),
                  hint: '********',
                  icon: Icons.lock_person_outlined,
                  obscureText: _obscureConfirm,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  suffixIcon: IconButton(
                    onPressed: () => setState(
                      () => _obscureConfirm = !_obscureConfirm,
                    ),
                    icon: Icon(
                      _obscureConfirm
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                  validator: (value) {
                    if ((value ?? '').isEmpty) {
                      return language.pick(
                        russian: 'Повторите новый пароль',
                        kazakh: 'Жаңа құпиясөзді қайталаңыз',
                        english: 'Repeat the new password',
                      );
                    }
                    if (value != _passwordCtrl.text) {
                      return language.pick(
                        russian: 'Пароли не совпадают',
                        kazakh: 'Құпиясөздер сәйкес емес',
                        english: 'Passwords do not match',
                      );
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                AuthGradientButton(
                  label: language.pick(
                    russian: 'Обновить пароль',
                    kazakh: 'Құпиясөзді жаңарту',
                    english: 'Update password',
                  ),
                  isLoading: auth.isLoading,
                  onPressed: auth.isLoading ? null : _submit,
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: auth.isLoading ? null : _cancel,
                  child: Text(
                    language.pick(
                      russian: 'Отмена',
                      kazakh: 'Бас тарту',
                      english: 'Cancel',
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
