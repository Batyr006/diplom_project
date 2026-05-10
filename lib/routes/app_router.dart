import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/auth/auth_controller.dart';
import '../models/quiz_difficulty.dart';
import '../ui/screens/auth/forgot_password_screen.dart';
import '../ui/screens/auth/login_screen.dart';
import '../ui/screens/auth/confirm_email_screen.dart';
import '../ui/screens/auth/register_screen.dart';
import '../ui/screens/auth/reset_password_screen.dart';
import '../ui/screens/profile/profile_edit_screen.dart';
import '../ui/screens/profile/profile_screen.dart';
import '../ui/screens/profile/settings_screen.dart';
import '../ui/screens/profile/syllabus_library_screen.dart';
import '../ui/screens/admin/admin_dashboard_screen.dart';
import '../ui/screens/admin/admin_user_details_screen.dart';
import '../ui/screens/reminders/reminders_screen.dart';
import '../ui/screens/results/analytics_screen.dart';
import '../ui/screens/results/results_screen.dart';
import '../ui/screens/shell/bottom_shell.dart';
import '../ui/screens/splash/splash_screen.dart';
import '../ui/screens/subjects/subject_details_screen.dart';
import '../ui/screens/subjects/subjects_screen.dart';
import '../ui/screens/topics/syllabus_import_screen.dart';
import '../ui/screens/topics/topic_explain_screen.dart';
import '../ui/screens/topics/topic_quiz_screen.dart';
import '../ui/screens/topics/topic_screen.dart';
import 'routes.dart';

// Главный маршрутизатор приложения (GoRouter). Отвечает за навигацию и защиту экранов (редирект на логин, если нет токена).
class AppRouter {
  static final AuthController _auth = AuthController.instance;

  static final GoRouter router = GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: _auth,
    // Логика перенаправления: проверяет, залогинен ли пользователь и куда он пытается зайти.
    redirect: (context, state) {
      final isReady = _auth.isReady;
      final isLoggedIn = _auth.isAuthenticated;
      final isPasswordRecovery = _auth.isPasswordRecovery;
      final loc = state.matchedLocation;

      final isAuthPage =
          loc == Routes.login ||
          loc == Routes.register ||
          loc == Routes.confirmEmail ||
          loc == Routes.forgotPassword ||
          loc == '/auth-callback';
      final isSplash = loc == Routes.splash;
      final isResetPassword = loc == Routes.resetPassword;

      if (!isReady) {
        return isSplash ? null : Routes.splash;
      }

      if (isPasswordRecovery) {
        return isResetPassword ? null : Routes.resetPassword;
      }

      if (!isLoggedIn) {
        if (isAuthPage) return null;
        return Routes.login;
      }

      if (isAuthPage || isSplash || isResetPassword) {
        return Routes.subjects;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: Routes.splash,
        pageBuilder: (context, state) =>
            const MaterialPage(child: SplashScreen()),
      ),
      GoRoute(
        path: Routes.login,
        pageBuilder: (context, state) =>
            const MaterialPage(child: LoginScreen()),
      ),
      GoRoute(
        path: Routes.register,
        pageBuilder: (context, state) =>
            const MaterialPage(child: RegisterScreen()),
      ),
      GoRoute(
        path: Routes.confirmEmail,
        pageBuilder: (context, state) => MaterialPage(
          child: ConfirmEmailScreen(
            email: state.uri.queryParameters['email']?.trim() ?? '',
          ),
        ),
      ),
      GoRoute(
        path: Routes.forgotPassword,
        pageBuilder: (context, state) =>
            const MaterialPage(child: ForgotPasswordScreen()),
      ),
      GoRoute(
        path: Routes.resetPassword,
        pageBuilder: (context, state) =>
            const MaterialPage(child: ResetPasswordScreen()),
      ),
      GoRoute(
        path: '/auth-callback',
        pageBuilder: (context, state) => const MaterialPage(
          child: Scaffold(body: Center(child: CircularProgressIndicator())),
        ),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            BottomShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: Routes.subjects,
            pageBuilder: (context, state) =>
                const MaterialPage(child: SubjectsScreen()),
            routes: [
              GoRoute(
                path: ':id',
                name: 'subject-details',
                pageBuilder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return MaterialPage(
                    child: SubjectDetailsScreen(subjectId: id),
                  );
                },
                routes: [
                  GoRoute(
                    path: Routes.syllabusImport,
                    name: 'syllabus-import',
                    pageBuilder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>;
                      return MaterialPage(
                        child: SyllabusImportScreen(
                          subjectId: state.pathParameters['id']!,
                          subjectTitle: extra['subjectTitle'] as String,
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: Routes.topic,
                    name: 'topic',
                    pageBuilder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>;
                      return MaterialPage(
                        child: TopicScreen(
                          topic: extra['topic'],
                          subjectTitle: extra['subjectTitle'] as String,
                          subjectId: state.pathParameters['id']!,
                        ),
                      );
                    },
                    routes: [
                      GoRoute(
                        path: Routes.topicExplain,
                        name: 'topic-explain',
                        pageBuilder: (context, state) {
                          final extra = state.extra as Map<String, dynamic>;
                          return MaterialPage(
                            child: TopicExplainScreen(
                              topic: extra['topic'],
                              subjectTitle: extra['subjectTitle'] as String,
                              subjectId: state.pathParameters['id']!,
                            ),
                          );
                        },
                      ),
                      GoRoute(
                        path: Routes.topicQuiz,
                        name: 'topic-quiz',
                        pageBuilder: (context, state) {
                          final extra = state.extra as Map<String, dynamic>;
                          return MaterialPage(
                            child: TopicQuizScreen(
                              topic: extra['topic'],
                              subjectTitle: extra['subjectTitle'] as String,
                              subjectId: state.pathParameters['id']!,
                              initialDifficulty: quizDifficultyFromCode(
                                extra['difficulty'] as String?,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: Routes.reminders,
            pageBuilder: (context, state) =>
                const MaterialPage(child: RemindersScreen()),
          ),
          GoRoute(
            path: Routes.results,
            pageBuilder: (context, state) =>
                const MaterialPage(child: ResultsScreen()),
            routes: [
              GoRoute(
                path: 'analytics',
                pageBuilder: (context, state) =>
                    const MaterialPage(child: AnalyticsScreen()),
              ),
            ],
          ),
          GoRoute(
            path: Routes.profile,
            pageBuilder: (context, state) =>
                const MaterialPage(child: ProfileScreen()),
            routes: [
              GoRoute(
                path: 'settings',
                pageBuilder: (context, state) =>
                    const MaterialPage(child: SettingsScreen()),
              ),
              GoRoute(
                path: 'edit',
                name: 'profile-edit',
                pageBuilder: (context, state) =>
                    const MaterialPage(child: ProfileEditScreen()),
              ),
              GoRoute(
                path: 'syllabus-library',
                name: 'syllabus-library',
                pageBuilder: (context, state) =>
                    const MaterialPage(child: SyllabusLibraryScreen()),
              ),
              GoRoute(
                path: 'admin',
                name: 'admin-dashboard',
                pageBuilder: (context, state) =>
                    const MaterialPage(child: AdminDashboardScreen()),
                routes: [
                  GoRoute(
                    path: 'user',
                    name: 'admin-user-details',
                    pageBuilder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>? ?? {};
                      final userId = state.uri.queryParameters['id'] ?? '';
                      return MaterialPage(
                        child: AdminUserDetailsScreen(
                          userId: userId,
                          userData: extra,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
    errorPageBuilder: (context, state) => MaterialPage(
      child: Scaffold(
        appBar: AppBar(title: const Text('Ошибка')),
        body: Center(child: Text(state.error.toString())),
      ),
    ),
  );
}
