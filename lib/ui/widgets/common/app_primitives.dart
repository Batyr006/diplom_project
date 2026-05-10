import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

enum AppBadgeTone { neutral, primary, success, warning, danger }

// Универсальная карточка с тенью, скруглением и поддержкой нажатия.
class AppSurfaceCard extends StatelessWidget {
  const AppSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = AppTheme.cardRadius,
    this.onTap,
    this.backgroundColor,
    this.borderColor,
    this.shadow = AppTheme.cardShadow,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Color? borderColor;
  final List<BoxShadow> shadow;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border =
        borderColor ??
        (isDark ? const Color(0xFF2A2C36) : const Color(0xFFE9ECF6));

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border),
        boxShadow: shadow,
      ),
      child: child,
    );

    if (onTap == null) return card;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: card,
      ),
    );
  }
}

// Кнопка с градиентным фоном и индикатором загрузки.
class AppGradientButton extends StatelessWidget {
  const AppGradientButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.height = 56,
    this.borderRadius = AppTheme.fieldRadius,
    this.gradient = AppTheme.brandGradient,
    this.disabledGradient = AppTheme.disabledBrandGradient,
    this.shadow = AppTheme.cardShadow,
    this.leading,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final double height;
  final double borderRadius;
  final Gradient gradient;
  final Gradient disabledGradient;
  final List<BoxShadow> shadow;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null || isLoading;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: disabled ? disabledGradient : gradient,
        boxShadow: disabled ? const [] : shadow,
      ),
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: disabled ? null : onPressed,
            borderRadius: BorderRadius.circular(borderRadius),
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (leading != null) ...[
                          leading!,
                          const SizedBox(width: 10),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

// Горизонтальный индикатор прогресса (ProgressBar).
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    super.key,
    required this.value,
    this.height = 8,
    this.color,
    this.gradient,
    this.backgroundColor,
    this.duration = const Duration(milliseconds: 260),
  }) : assert(color != null || gradient != null);

  final double value;
  final double height;
  final Color? color;
  final Gradient? gradient;
  final Color? backgroundColor;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final clampedValue = value.clamp(0.0, 1.0).toDouble();

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: height,
        child: ColoredBox(
          color: backgroundColor ?? const Color(0xFFF0F1F6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: AnimatedFractionallySizedBox(
              duration: duration,
              curve: Curves.easeOutCubic,
              widthFactor: clampedValue,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: gradient == null ? color : null,
                  gradient: gradient,
                ),
                child: SizedBox(height: height),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Текстовый бейдж (метка) с иконкой и разными цветовыми схемами (success, danger и т.д.).
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.tone = AppBadgeTone.neutral,
    this.icon,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  });

  final String label;
  final AppBadgeTone tone;
  final IconData? icon;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final style = _badgeStyle(tone);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: style.$1,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: style.$3),
      ),
      child: Padding(
        padding: padding,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: style.$2),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: style.$2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  (Color, Color, Color) _badgeStyle(AppBadgeTone tone) {
    switch (tone) {
      case AppBadgeTone.primary:
        return const (Color(0xFFF1ECFF), AppTheme.primary, Color(0xFFE0D7FF));
      case AppBadgeTone.success:
        return const (Color(0xFFE9FBF3), AppTheme.success, Color(0xFFC6EFD9));
      case AppBadgeTone.warning:
        return const (Color(0xFFFFF4E5), AppTheme.warning, Color(0xFFFAD7A0));
      case AppBadgeTone.danger:
        return const (Color(0xFFFFECEA), AppTheme.danger, Color(0xFFF7C8C3));
      case AppBadgeTone.neutral:
        return const (Color(0xFFF6F7FB), Color(0xFF667085), Color(0xFFE7EAF4));
    }
  }
}

// Кнопка-переключатель (Pill) для выбора одного из вариантов.
class AppChoicePill extends StatelessWidget {
  const AppChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedText = selected ? Colors.white : null;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          padding: padding,
          decoration: BoxDecoration(
            color: selected
                ? null
                : (isDark ? const Color(0xFF17181F) : Colors.white),
            gradient: selected ? AppTheme.brandGradient : null,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? Colors.transparent
                  : (isDark
                        ? const Color(0xFF2A2C36)
                        : const Color(0xFFE7EAF4)),
            ),
            boxShadow: selected ? AppTheme.cardShadow : const [],
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: selectedText ?? Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

// Квадратный бейдж с иконкой и фоновым градиентом.
class AppIconBadge extends StatelessWidget {
  const AppIconBadge({
    super.key,
    required this.icon,
    this.size = 48,
    this.iconSize = 22,
    this.gradient,
    this.backgroundColor,
    this.foregroundColor = Colors.white,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final Gradient? gradient;
  final Color? backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: gradient == null ? backgroundColor ?? AppTheme.primary : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: SizedBox(
        width: size,
        height: size,
        child: Icon(icon, color: foregroundColor, size: iconSize),
      ),
    );
  }
}
