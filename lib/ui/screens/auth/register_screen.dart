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
import '../../widgets/auth/auth_form_widgets.dart';
import 'auth_shell.dart';

// Экран регистрации (Register Screen). Позволяет новым пользователям создать аккаунт.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Ключ формы для валидации введенных данных
  final _formKey = GlobalKey<FormState>();
  // Контроллеры для полей ввода (Имя, Email, Пароль)
  final _fullNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure1 = true;
  bool _obscure2 = true;
  bool _submitting = false;

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  // Основная функция регистрации. Отправляет данные на сервер и инициализирует контроллеры.
  Future<void> _submit() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);

    final settingsController = context.read<SettingsController>();
    final topicsController = context.read<TopicsController>();
    final subjectsController = context.read<SubjectsController>();
    final remindersController = context.read<RemindersController>();
    final resultsController = context.read<ResultsController>();
    final email = _emailCtrl.text.trim();

    try {
      final signedIn = await AuthController.instance.signUp(
        email: email,
        password: _passwordCtrl.text,
        fullName: _fullNameCtrl.text.trim(),
        languageCode: settingsController.language.code,
      );

      if (!mounted) return;
      if (signedIn) {
        await settingsController.load();
        if (!mounted) return;
        topicsController.clearState();
        await subjectsController.loadSubjects();
        await remindersController.loadReminders();
        await resultsController.loadResults();
        if (!mounted) return;
        context.go(Routes.subjects);
        return;
      }

      final confirmEmailUri = Uri(
        path: Routes.confirmEmail,
        queryParameters: {'email': email},
      );
      context.go(confirmEmailUri.toString());
    } catch (e) {
      final language = settingsController.language;
      final rawError = e.toString().toLowerCase();
      final String errorMessage;
      if (rawError.contains('already registered') ||
          rawError.contains('email already registered') ||
          rawError.contains('user already registered')) {
        errorMessage = language.pick(
          russian: 'Этот email уже зарегистрирован. Войдите или восстановите пароль.',
          kazakh: 'Бұл email тіркелген. Кіріңіз немесе құпиясөзді қалпына келтіріңіз.',
          english: 'This email is already registered. Sign in or reset your password.',
        );
      } else {
        errorMessage = language.pick(
          russian: 'Ошибка регистрации: $e',
          kazakh: 'Тіркелу қатесі: $e',
          english: 'Registration error: $e',
        );
      }
      _showError(errorMessage);
    } finally {
      if (mounted) setState(() => _submitting = false);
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

  // Главная функция отрисовки экрана регистрации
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
          title: t['signUpTitle'],
          subtitle: language.pick(
            russian: 'Создайте аккаунт и начните обучение',
            kazakh: 'Аккаунт жасап, оқуды бастаңыз',
            english: 'Create your account and start learning',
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
                AuthTextField(
                  controller: _fullNameCtrl,
                  label: t['fullName'],
                  hint: t['yourName'],
                  icon: Icons.person_outline_rounded,
                  textCapitalization: TextCapitalization.words,
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return language.pick(
                        russian: 'Введите имя',
                        kazakh: 'Атыңызды енгізіңіз',
                        english: 'Enter your name',
                      );
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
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
                AuthTextField(
                  controller: _passwordCtrl,
                  label: t['password'],
                  hint: t['passwordHint'],
                  icon: Icons.lock_outline_rounded,
                  obscureText: _obscure1,
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure1 = !_obscure1),
                    icon: Icon(
                      _obscure1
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
                const SizedBox(height: 18),
                AuthTextField(
                  controller: _confirmCtrl,
                  label: t['confirmPassword'],
                  hint: t['passwordHint'],
                  icon: Icons.lock_person_outlined,
                  obscureText: _obscure2,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure2 = !_obscure2),
                    icon: Icon(
                      _obscure2
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                  validator: (value) {
                    if ((value ?? '').isEmpty) {
                      return language.pick(
                        russian: 'Повторите пароль',
                        kazakh: 'Құпиясөзді қайталаңыз',
                        english: 'Repeat your password',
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
                const SizedBox(height: 18),
                AuthGradientButton(
                  label: t['signUpAction'],
                  isLoading: _submitting || auth.isLoading,
                  onPressed: (_submitting || auth.isLoading) ? null : _submit,
                ),
                const SizedBox(height: 16),
                Text(
                  language.pick(
                    russian:
                        'После регистрации нужно подтвердить email. До подтверждения вход будет заблокирован.',
                    kazakh:
                        'Тіркелгеннен кейін email растау керек. Расталғанға дейін кіру бұғатталады.',
                    english:
                        'After sign up, confirm your email before you can log in.',
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 20),
                AuthFooterLink(
                  leadingText: '${t['alreadyHaveAccount']} ',
                  actionText: t['loginAction'],
                  onTap: auth.isLoading ? null : () => context.go(Routes.login),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
