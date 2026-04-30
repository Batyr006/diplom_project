import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class AppBranding {
  const AppBranding._();

  static const String appName = 'AI Study';
  static const String logoAsset = 'assets/branding/app_logo.png';
}

class AppBrandLogo extends StatelessWidget {
  const AppBrandLogo({
    super.key,
    this.size = 56,
    this.radius,
    this.padding = 0,
    this.backgroundColor,
    this.shadow,
  });

  final double size;
  final double? radius;
  final double padding;
  final Color? backgroundColor;
  final List<BoxShadow>? shadow;

  @override
  Widget build(BuildContext context) {
    final resolvedRadius = radius ?? size * 0.28;
    final content = Image.asset(
      AppBranding.logoAsset,
      width: size,
      height: size,
      fit: BoxFit.contain,
    );

    if (padding <= 0 && backgroundColor == null && shadow == null) {
      return content;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(resolvedRadius),
        boxShadow: shadow,
      ),
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(resolvedRadius - padding / 2),
          child: content,
        ),
      ),
    );
  }
}

class AppBrandLockup extends StatelessWidget {
  const AppBrandLockup({
    super.key,
    this.logoSize = 56,
    this.title = AppBranding.appName,
    this.subtitle,
    this.gap = 14,
    this.center = false,
  });

  final double logoSize;
  final String title;
  final String? subtitle;
  final double gap;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final crossAxisAlignment = center
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;

    return Row(
      mainAxisSize: center ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AppBrandLogo(size: logoSize),
        SizedBox(width: gap),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: crossAxisAlignment,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: center ? TextAlign.center : TextAlign.start,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.8,
                ),
              ),
              if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: center ? TextAlign.center : TextAlign.start,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppTheme.mutedText,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
