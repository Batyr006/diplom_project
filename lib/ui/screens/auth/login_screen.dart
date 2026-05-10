import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../controllers/auth/auth_controller.dart';
import '../../../controllers/reminders/reminders_controller.dart';
import '../../../controllers/results/results_controller.dart';
import '../../../controllers/settings/settings_controller.dart';
import '../../../controllers/subjects/subjects_controller.dart';
import '../../../controllers/topics/topics_controller.dart';
import '../../../routes/routes.dart';
import '../../../services/auth/auth_error_formatter.dart';
import '../../../services/auth/auth_flow_exception.dart';
import '../../theme/app_theme.dart';
import '../../widgets/auth/auth_form_widgets.dart';
import 'auth_shell.dart';

// Экран авторизации (Login Screen). Отображает форму для ввода email и пароля.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Ключ формы, используется для валидации (проверки) введенных данных
  final _formKey = GlobalKey<FormState>();
  // Контроллер для чтения текста из поля Email
  final _emailCtrl = TextEditingController();
  // Контроллер для чтения текста из поля Пароля
  final _passwordCtrl = TextEditingController();
  // Состояние: скрыт ли пароль точками (true - скрыт)
  bool _obscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  // Функция, которая срабатывает при нажатии на кнопку "Войти"
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final settingsController = context.read<SettingsController>();
    final topicsController = context.read<TopicsController>();
    final subjectsController = context.read<SubjectsController>();
    final remindersController = context.read<RemindersController>();
    final resultsController = context.read<ResultsController>();

    try {
      await AuthController.instance.signIn(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
      );

      if (!mounted) return;
      await settingsController.load();
      if (!mounted) return;
      topicsController.clearState();
      await subjectsController.loadSubjects();
      await remindersController.loadReminders();
      await resultsController.loadResults();
      if (!mounted) return;
      context.go(Routes.subjects);
    } on AuthFlowException catch (e) {
      _showError(e.message);
    } catch (e) {
      final language = settingsController.language;
      _showError(
        language.pick(
          russian: 'Ошибка входа: $e',
          kazakh: 'Кіру қатесі: $e',
          english: 'Login error: $e',
        ),
      );
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    final language = context.read<SettingsController>().language;
    final friendly = formatAuthError(msg, language);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(friendly)));
  }

  // Главный метод построения UI. Отрисовывает все "дивы" и компоненты на экране.
  @override
  Widget build(BuildContext context) {
    final auth = AuthController.instance;
    final settings = context.watch<SettingsController>();
    final t = settings.strings;
    final language = settings.language;

    return AnimatedBuilder(
      animation: auth,
      builder: (context, _) {
        return AuthShell(
          title: t['loginTitle'],
          subtitle: language.pick(
            russian: 'Добро пожаловать! Войдите в свой аккаунт',
            kazakh: 'Қош келдіңіз! Аккаунтыңызға кіріңіз',
            english: 'Welcome back! Sign in to your account',
          ),
          headerSupplement: AuthLanguageSelector(
            selected: language,
            onSelected: (item) => settings.updateLanguage(item),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Поле ввода: Email
                AuthTextField(
                  controller: _emailCtrl,
                  label: t['email'],
                  hint: 'student@example.com',
                  icon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    final trimmed = (value ?? '').trim();
                    if (trimmed.isEmpty) {
                      return language.pick(
                        russian: 'Введите email',
                        kazakh: 'Email енгізіңіз',
                        english: 'Enter your email',
                      );
                    }
                    if (!trimmed.contains('@')) {
                      return language.pick(
                        russian: 'Некорректный email',
                        kazakh: 'Email қате енгізілген',
                        english: 'Invalid email',
                      );
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                // Поле ввода: Пароль
                AuthTextField(
                  controller: _passwordCtrl,
                  label: t['password'],
                  hint: t['passwordHint'],
                  icon: Icons.lock_outline_rounded,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                  validator: (value) {
                    if ((value ?? '').isEmpty) {
                      return language.pick(
                        russian: 'Введите пароль',
                        kazakh: 'Құпиясөзді енгізіңіз',
                        english: 'Enter your password',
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
                const SizedBox(height: 8),
                // Кнопка: "Забыли пароль?" (перенаправляет на экран восстановления)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: auth.isLoading
                        ? null
                        : () => context.go(Routes.forgotPassword),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      t['forgotPassword'],
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Главная кнопка: "Войти"
                AuthGradientButton(
                  label: t['loginAction'],
                  isLoading: auth.isLoading,
                  onPressed: auth.isLoading ? null : _submit,
                ),
                const SizedBox(height: 20),
                // Нижняя ссылка: "Нет аккаунта? Зарегистрироваться"
                AuthFooterLink(
                  leadingText: '${t['dontHaveAccount']} ',
                  actionText: t['signUpAction'],
                  onTap: auth.isLoading
                      ? null
                      : () => context.go(Routes.register),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
