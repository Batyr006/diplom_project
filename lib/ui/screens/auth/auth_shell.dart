import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/auth/auth_form_widgets.dart';
import '../../widgets/common/app_layout.dart';

// Оболочка (Shell) для всех экранов авторизации. Задает общий фон и структуру.
class AuthShell extends StatelessWidget {
  const AuthShell({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.headerSupplement,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? headerSupplement;

  @override
  Widget build(BuildContext context) {
    // Определяем тему и цвета фона.
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLightAlt,
      body: Stack(
        children: [
          // Subtle gradient decoration at top
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 220,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primary.withValues(alpha: isDark ? 0.08 : 0.04),
                    AppTheme.secondary.withValues(alpha: isDark ? 0.04 : 0.02),
                    Colors.transparent,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: AppViewport(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Logo row
                      const AuthLogo(),
                      const SizedBox(height: 40),
                      // Title
                      Text(
                        title,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          height: 1.15,
                        ),
                      ),
                      // Subtitle
                      if (subtitle != null && subtitle!.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            subtitle!,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              height: 1.4,
                            ),
                          ),
                        ),
                      // Language selector or other supplement
                      if (headerSupplement != null) ...[
                        const SizedBox(height: 20),
                        headerSupplement!,
                      ],
                      const SizedBox(height: 28),
                      // Form content
                      child,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
