import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

// Ограничивает ширину контента для удобного чтения на планшетах и вебе.
class AppViewport extends StatelessWidget {
  const AppViewport({
    super.key,
    required this.child,
    this.maxWidth = AppTheme.mobileViewportMaxWidth,
    this.alignment = Alignment.topCenter,
    this.expandHeight = false,
  });

  final Widget child;
  final double maxWidth;
  final Alignment alignment;
  final bool expandHeight;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(constraints.maxWidth, maxWidth);
        final height = expandHeight && constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : null;
        return Align(
          alignment: alignment,
          child: SizedBox(width: width, height: height, child: child),
        );
      },
    );
  }
}

// Ограничивает ширину контента по стандартам дизайна.
class AppContentWidth extends StatelessWidget {
  const AppContentWidth({
    super.key,
    required this.child,
    this.maxWidth = AppTheme.contentMaxWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}

// Шапка с градиентным фоном, заголовком и подзаголовком.
class AppGradientHeader extends StatelessWidget {
  const AppGradientHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.leading,
    this.trailing,
    this.height,
    this.minHeight = 110,
    this.padding = const EdgeInsets.fromLTRB(24, 16, 24, 28),
    this.gradient = AppTheme.brandGradient,
    this.safeAreaTop = false,
    this.maxWidth = AppTheme.contentMaxWidth,
  });

  final String title;
  final String subtitle;
  final Widget? leading;
  final Widget? trailing;
  final double? height;
  final double minHeight;
  final EdgeInsetsGeometry padding;
  final Gradient gradient;
  final bool safeAreaTop;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasControls = leading != null || trailing != null;
    final content = Padding(
      padding: padding,
      child: AppContentWidth(
        maxWidth: maxWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasControls) ...[
              Row(children: [if (leading != null) leading!, const Spacer(), if (trailing != null) trailing!]),
              const SizedBox(height: 12),
            ],
            Text(
              title,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: Colors.white.withValues(alpha: 0.92),
              ),
            ),
          ],
        ),
      ),
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(gradient: gradient),
      child: safeAreaTop
          ? SafeArea(
              bottom: false,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minHeight),
                child: content,
              ),
            )
          : ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: content,
            ),
    );
  }
}

// Фоновый слой с декоративными светящимися кругами.
class AppAmbientBackground extends StatelessWidget {
  const AppAmbientBackground({
    super.key,
    required this.child,
    this.backgroundColor,
  });

  final Widget child;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ColoredBox(
      color:
          backgroundColor ??
          (isDark ? AppTheme.surfaceDark : AppTheme.surfaceLightAlt),
      child: Stack(
        children: [
          Positioned(
            top: -110,
            right: -70,
            child: _GlowOrb(
              size: 260,
              colors: [
                const Color(0x336C63FF),
                isDark ? const Color(0x228B84FF) : const Color(0x11B04CFF),
              ],
            ),
          ),
          Positioned(
            bottom: -60,
            left: -40,
            child: _GlowOrb(
              size: 180,
              colors: [
                isDark ? const Color(0x228B84FF) : const Color(0x226C63FF),
                const Color(0x11FFFFFF),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

// Кнопка действия в шапке (например, назад или настройки).
class AppHeaderActionButton extends StatelessWidget {
  const AppHeaderActionButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.foregroundColor = Colors.white,
    this.size = 40,
    this.iconSize = 24,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color foregroundColor;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      icon: Icon(icon, color: foregroundColor, size: iconSize),
      padding: EdgeInsets.zero,
      constraints: BoxConstraints(minHeight: size, minWidth: size),
      splashRadius: size / 1.5,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.colors});

  final double size;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SizedBox(width: size, height: size),
      ),
    );
  }
}
