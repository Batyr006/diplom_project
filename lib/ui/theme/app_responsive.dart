import 'package:flutter/widgets.dart';

enum AppPhoneTier { compact, regular, wide, expandedPhone }

@immutable
// Утилита для управления адаптивностью интерфейса. Позволяет динамически изменять отступы и размеры в зависимости от ширины экрана.
class AppResponsiveLayout {
  const AppResponsiveLayout._({
    required this.width,
    required this.textScale,
    required this.tier,
  });

  // Создает конфигурацию разметки на основе текущего контекста и ширины экрана.
  factory AppResponsiveLayout.of(BuildContext context, {double? width}) {
    final media = MediaQuery.maybeOf(context);
    final resolvedWidth = width ?? media?.size.width ?? 390;
    final resolvedTextScale = media?.textScaler.scale(1) ?? 1.0;

    return AppResponsiveLayout._(
      width: resolvedWidth,
      textScale: resolvedTextScale,
      tier: _tierForWidth(resolvedWidth),
    );
  }

  final double width;
  final double textScale;
  final AppPhoneTier tier;

  bool get isCompact => tier == AppPhoneTier.compact;
  bool get isRegular => tier == AppPhoneTier.regular;
  bool get isWide => tier == AppPhoneTier.wide;
  bool get isExpandedPhone => tier == AppPhoneTier.expandedPhone;
  bool get usesLargeText => textScale > 1.1;

  double get horizontalPadding {
    switch (tier) {
      case AppPhoneTier.compact:
        return 16;
      case AppPhoneTier.regular:
        return 20;
      case AppPhoneTier.wide:
        return 22;
      case AppPhoneTier.expandedPhone:
        return 24;
    }
  }

  double get cardPadding {
    switch (tier) {
      case AppPhoneTier.compact:
        return 16;
      case AppPhoneTier.regular:
        return 18;
      case AppPhoneTier.wide:
        return 20;
      case AppPhoneTier.expandedPhone:
        return 22;
    }
  }

  double get compactCardPadding {
    switch (tier) {
      case AppPhoneTier.compact:
        return 14;
      case AppPhoneTier.regular:
        return 16;
      case AppPhoneTier.wide:
        return 18;
      case AppPhoneTier.expandedPhone:
        return 18;
    }
  }

  double get largeRadius {
    switch (tier) {
      case AppPhoneTier.compact:
        return 22;
      case AppPhoneTier.regular:
        return 24;
      case AppPhoneTier.wide:
        return 26;
      case AppPhoneTier.expandedPhone:
        return 28;
    }
  }

  double get mediumRadius {
    switch (tier) {
      case AppPhoneTier.compact:
        return 18;
      case AppPhoneTier.regular:
        return 20;
      case AppPhoneTier.wide:
        return 22;
      case AppPhoneTier.expandedPhone:
        return 22;
    }
  }

  double get sectionGap {
    switch (tier) {
      case AppPhoneTier.compact:
        return 16;
      case AppPhoneTier.regular:
        return 18;
      case AppPhoneTier.wide:
        return 20;
      case AppPhoneTier.expandedPhone:
        return 22;
    }
  }

  double get compactGap {
    switch (tier) {
      case AppPhoneTier.compact:
        return 10;
      case AppPhoneTier.regular:
        return 12;
      case AppPhoneTier.wide:
        return 14;
      case AppPhoneTier.expandedPhone:
        return 14;
    }
  }

  double get iconBadgeSize {
    switch (tier) {
      case AppPhoneTier.compact:
        return 48;
      case AppPhoneTier.regular:
        return 52;
      case AppPhoneTier.wide:
        return 54;
      case AppPhoneTier.expandedPhone:
        return 56;
    }
  }

  double get iconBadgeIconSize {
    switch (tier) {
      case AppPhoneTier.compact:
        return 24;
      case AppPhoneTier.regular:
        return 26;
      case AppPhoneTier.wide:
        return 28;
      case AppPhoneTier.expandedPhone:
        return 28;
    }
  }

  double get circleButtonSize {
    switch (tier) {
      case AppPhoneTier.compact:
        return 44;
      case AppPhoneTier.regular:
        return 46;
      case AppPhoneTier.wide:
        return 48;
      case AppPhoneTier.expandedPhone:
        return 48;
    }
  }

  double get floatingCardOverlap {
    switch (tier) {
      case AppPhoneTier.compact:
        return 48;
      case AppPhoneTier.regular:
        return 52;
      case AppPhoneTier.wide:
        return 54;
      case AppPhoneTier.expandedPhone:
        return 56;
    }
  }

  int get titleMaxLines => isCompact || usesLargeText ? 3 : 2;
  int get subtitleMaxLines => isCompact || usesLargeText ? 4 : 3;
  bool get stackHeaderMeta => isCompact || usesLargeText;
  bool get stackSectionHeader => isCompact || usesLargeText;
  bool get stackActionCard => isCompact || usesLargeText;
  bool get stackQuizTopBar => isCompact && usesLargeText;
}

// Определяет категорию устройства (Tier) на основе его ширины.
AppPhoneTier _tierForWidth(double width) {
  if (width < 360) return AppPhoneTier.compact;
  if (width < 390) return AppPhoneTier.regular;
  if (width <= 430) return AppPhoneTier.wide;
  return AppPhoneTier.expandedPhone;
}
