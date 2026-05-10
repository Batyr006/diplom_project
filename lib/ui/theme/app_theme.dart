import 'package:flutter/material.dart';

// Глобальный класс темы. Содержит все константы: цвета, градиенты, радиусы и тени.
class AppTheme {
  // Основные цвета приложения (бренд-цвета)
  static const Color primary = Color(0xFF6C63FF);
  static const Color secondary = Color(0xFFB04CFF);
  static const Color tertiary = Color(0xFF00C98D);
  static const Color success = Color(0xFF12B76A);
  static const Color warning = Color(0xFFF79009);
  static const Color danger = Color(0xFFF04438);
  static const Color surfaceLight = Color(0xFFF7F7FC);
  static const Color surfaceLightAlt = Color(0xFFFCFCFF);
  static const Color surfaceDark = Color(0xFF111218);
  static const Color borderLight = Color(0xFFE7EAF4);
  static const Color cardDark = Color(0xFF1B1C23);
  static const Color outlineLight = Color(0xFFD9DDEC);
  static const Color outlineDark = Color(0xFF313341);
  static const Color mutedText = Color(0xFF667085);
  static const Color mutedSoftText = Color(0xFF98A2B3);
  static const double mobileViewportMaxWidth = 470;
  static const double contentMaxWidth = 560;
  static const double cardRadius = 24;
  static const double fieldRadius = 18;
  static const double pagePadding = 24;
  static const double sectionGap = 24;
  static const double itemGap = 16;
  static const double compactGap = 12;

  // Линейный градиент для кнопок и акцентов
  static const LinearGradient brandGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient disabledBrandGradient = LinearGradient(
    colors: [Color(0xFFBBB6FF), Color(0xFFD7B7FF)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient lessonGradient = LinearGradient(
    colors: [Color(0xFFBD3FF4), Color(0xFFE84DAE)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient successGradient = LinearGradient(
    colors: [Color(0xFF0DCC67), Color(0xFF08C98A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient dangerGradient = LinearGradient(
    colors: [Color(0xFFFF7A18), Color(0xFFFF4D5A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x120E1A33), blurRadius: 18, offset: Offset(0, 8)),
  ];

  static const List<BoxShadow> navShadow = [
    BoxShadow(color: Color(0x0F0E1A33), blurRadius: 16, offset: Offset(0, -2)),
  ];

  // Настройка Светлой темы (Light Theme). Здесь прописаны все цвета фона, текста и кнопок.
  static ThemeData light() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: primary,
      onPrimary: Colors.white,
      secondary: secondary,
      onSecondary: Colors.white,
      tertiary: tertiary,
      onTertiary: Colors.white,
      error: Color(0xFFD92D20),
      onError: Colors.white,
      surface: Colors.white,
      onSurface: Color(0xFF171A22),
      outline: outlineLight,
      outlineVariant: Color(0xFFE8EBF5),
      shadow: Color(0x1A0C1230),
      scrim: Color(0x80000000),
      inverseSurface: Color(0xFF20222A),
      onInverseSurface: Colors.white,
      inversePrimary: Color(0xFFC7C2FF),
      surfaceContainerHighest: Color(0xFFF1F3FA),
      onSurfaceVariant: Color(0xFF5B6174),
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surfaceLight,
    );

    return base.copyWith(
      textTheme: _textTheme(base.textTheme, colorScheme.onSurface),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFF171A22),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
      ),
      dividerColor: borderLight,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF171A22),
        contentTextStyle: _bodyMedium(Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(fieldRadius),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          backgroundColor: primary,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(fieldRadius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          foregroundColor: colorScheme.onSurface,
          side: const BorderSide(color: outlineLight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(fieldRadius),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hintStyle: _bodyMedium(const Color(0xFF95A0B6)),
        labelStyle: _bodyMedium(const Color(0xFF5B6174)),
        prefixIconColor: const Color(0xFF9AA3B8),
        suffixIconColor: const Color(0xFF9AA3B8),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: _inputBorder(outlineLight),
        enabledBorder: _inputBorder(outlineLight),
        focusedBorder: _inputBorder(primary, width: 1.6),
        errorBorder: _inputBorder(const Color(0xFFD92D20)),
        focusedErrorBorder: _inputBorder(const Color(0xFFD92D20), width: 1.6),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: primary,
        unselectedItemColor: mutedSoftText,
        elevation: 0,
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        side: const BorderSide(color: outlineLight),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        modalBackgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: Color(0xFFF0F1F6),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: StadiumBorder(),
      ),
    );
  }

  // Настройка Темной темы (Dark Theme). Используется при переключении режима в настройках.
  static ThemeData dark() {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF8B84FF),
      onPrimary: Colors.white,
      secondary: Color(0xFFC679FF),
      onSecondary: Colors.white,
      tertiary: Color(0xFF22D39F),
      onTertiary: Colors.black,
      error: Color(0xFFFF7A7A),
      onError: Colors.black,
      surface: cardDark,
      onSurface: Color(0xFFF3F4F8),
      outline: outlineDark,
      outlineVariant: Color(0xFF2A2C36),
      shadow: Color(0x66000000),
      scrim: Color(0x99000000),
      inverseSurface: Color(0xFFF4F3FA),
      onInverseSurface: Color(0xFF171A22),
      inversePrimary: primary,
      surfaceContainerHighest: Color(0xFF20212A),
      onSurfaceVariant: Color(0xFFA9ADC2),
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surfaceDark,
    );

    return base.copyWith(
      textTheme: _textTheme(base.textTheme, colorScheme.onSurface),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: cardDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
      ),
      dividerColor: const Color(0xFF2A2C36),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFFF3F4F8),
        contentTextStyle: _bodyMedium(const Color(0xFF171A22)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          backgroundColor: colorScheme.primary,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(fieldRadius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          foregroundColor: colorScheme.onSurface,
          side: const BorderSide(color: outlineDark),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(fieldRadius),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colorScheme.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1F212A),
        hintStyle: _bodyMedium(const Color(0xFF8A90A5)),
        labelStyle: _bodyMedium(const Color(0xFFA9ADC2)),
        prefixIconColor: const Color(0xFF8A90A5),
        suffixIconColor: const Color(0xFF8A90A5),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: _inputBorder(outlineDark),
        enabledBorder: _inputBorder(outlineDark),
        focusedBorder: _inputBorder(colorScheme.primary, width: 1.6),
        errorBorder: _inputBorder(const Color(0xFFFF7A7A)),
        focusedErrorBorder: _inputBorder(const Color(0xFFFF7A7A), width: 1.6),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Color(0xFF17181F),
        selectedItemColor: Color(0xFF9A94FF),
        unselectedItemColor: Color(0xFF8A90A5),
        elevation: 0,
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        side: const BorderSide(color: outlineDark),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: cardDark,
        modalBackgroundColor: cardDark,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: Color(0xFF8B84FF),
        linearTrackColor: Color(0xFF242734),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Color(0xFF8B84FF),
        foregroundColor: Colors.white,
        elevation: 4,
        shape: StadiumBorder(),
      ),
    );
  }

  static TextTheme _textTheme(TextTheme base, Color color) {
    return base.copyWith(
      headlineLarge: base.headlineLarge?.copyWith(
        color: color,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
      ),
      headlineMedium: base.headlineMedium?.copyWith(
        color: color,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
      ),
      headlineSmall: base.headlineSmall?.copyWith(
        color: color,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
      ),
      titleLarge: base.titleLarge?.copyWith(
        color: color,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
      titleMedium: base.titleMedium?.copyWith(
        color: color,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      bodyLarge: base.bodyLarge?.copyWith(
        color: color,
        fontSize: 16,
        height: 1.35,
      ),
      bodyMedium: _bodyMedium(color),
      bodySmall: base.bodySmall?.copyWith(
        color: color.withValues(alpha: 0.72),
        fontSize: 13,
        height: 1.35,
      ),
      labelLarge: base.labelLarge?.copyWith(
        color: color,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  static TextStyle _bodyMedium(Color color) {
    return TextStyle(color: color, fontSize: 14.5, height: 1.35);
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(fieldRadius),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
