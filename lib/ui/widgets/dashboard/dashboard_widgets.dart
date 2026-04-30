import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../common/app_layout.dart';
import '../common/app_primitives.dart';

double dashboardHorizontalPadding(double width) {
  if (width < 360) return 16;
  if (width < AppTheme.mobileViewportMaxWidth) return 20;
  return 24;
}

class DashboardPageHeader extends StatelessWidget {
  const DashboardPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.leading,
    this.trailing,
    this.minHeight = 110,
    this.safeAreaTop = true,
  });

  final String title;
  final String subtitle;
  final Widget? leading;
  final Widget? trailing;
  final double minHeight;
  final bool safeAreaTop;

  @override
  Widget build(BuildContext context) {
    return AppGradientHeader(
      title: title,
      subtitle: subtitle,
      leading: leading,
      trailing: trailing,
      minHeight: minHeight,
      safeAreaTop: safeAreaTop,
    );
  }
}

class DashboardWidthClamp extends StatelessWidget {
  const DashboardWidthClamp({
    super.key,
    required this.child,
    this.maxWidth = 560,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return AppContentWidth(maxWidth: maxWidth, child: child);
  }
}

class DashboardCard extends StatelessWidget {
  const DashboardCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 22,
    this.onTap,
    this.backgroundColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final card = AppSurfaceCard(
      padding: padding,
      radius: radius,
      backgroundColor: backgroundColor,
      child: child,
    );

    if (onTap == null) return card;

    return AppSurfaceCard(
      padding: padding,
      radius: radius,
      backgroundColor: backgroundColor,
      onTap: onTap,
      child: child,
    );
  }
}

class DashboardFilterPill extends StatelessWidget {
  const DashboardFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: AppChoicePill(label: label, selected: selected, onTap: onTap),
    );
  }
}

class DashboardProgressBar extends StatelessWidget {
  const DashboardProgressBar({
    super.key,
    required this.value,
    required this.color,
    this.height = 8,
  });

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return AppProgressBar(
      value: value,
      color: color,
      height: height,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
    );
  }
}
