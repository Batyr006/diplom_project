import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'controllers/reminders/reminders_controller.dart';
import 'controllers/results/results_controller.dart';
import 'controllers/settings/settings_controller.dart';
import 'controllers/subjects/subjects_controller.dart';
import 'controllers/topics/topics_controller.dart';
import 'models/app_language.dart';
import 'routes/app_router.dart';
import 'ui/theme/app_theme.dart';
import 'ui/widgets/common/app_branding.dart';

// Главный виджет приложения, настраивает провайдеры (стейт-менеджмент), темы и роутер (навигацию)
// Главный виджет приложения (MyApp). Здесь настраивается навигация, темы и глобальные провайдеры.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // Основной метод сборки приложения. Настраивает MaterialApp и MultiProvider.
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SubjectsController()),
        ChangeNotifierProvider(create: (_) => TopicsController()),
        ChangeNotifierProvider(create: (_) => RemindersController()),
        ChangeNotifierProvider(create: (_) => ResultsController()),
        ChangeNotifierProvider(create: (_) => SettingsController()..load()),
      ],
      child: Consumer<SettingsController>(
        builder: (context, settings, _) => MaterialApp.router(
          debugShowCheckedModeBanner: false,
          title: AppBranding.appName,
          locale: settings.locale,
          supportedLocales: AppLanguage.values
              .map((item) => item.locale)
              .toList(),
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          themeMode: settings.themeMode,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          routerConfig: AppRouter.router,
        ),
      ),
    );
  }
}
