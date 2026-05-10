import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../controllers/settings/settings_controller.dart';
import '../../../routes/routes.dart';
import '../../theme/app_theme.dart';

// Главная оболочка приложения (Bottom Shell). Содержит нижнее меню навигации и отображает текущую страницу.
class BottomShell extends StatelessWidget {
  final Widget child;
  final String location;

  const BottomShell({super.key, required this.child, required this.location});

  int _indexFromLocation(String location) {
    if (location.startsWith(Routes.subjects)) return 0;
    if (location.startsWith(Routes.reminders)) return 1;
    if (location.startsWith(Routes.results)) return 2;
    if (location.startsWith(Routes.profile)) return 3;
    return 0;
  }

  bool _shouldShowBottomBar(String location) {
    if (location.startsWith(Routes.reminders) ||
        location.startsWith(Routes.results) ||
        location.startsWith(Routes.profile)) {
      return true;
    }

    if (!location.startsWith(Routes.subjects)) {
      return false;
    }

    final isFullscreenTopicFlow =
        location.endsWith('/${Routes.topicExplain}') ||
        location.endsWith('/${Routes.topicQuiz}');

    return !isFullscreenTopicFlow;
  }

  // Обработка нажатия на элемент меню. Перенаправляет пользователя по соответствующему пути.
  void _goByIndex(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go(Routes.subjects);
        break;
      case 1:
        context.go(Routes.reminders);
        break;
      case 2:
        context.go(Routes.results);
        break;
      case 3:
        context.go(Routes.profile);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final routerLocation = GoRouter.of(
      context,
    ).routeInformationProvider.value.uri.path;
    final effectiveLocation = routerLocation.isEmpty
        ? location
        : routerLocation;
    final currentIndex = _indexFromLocation(effectiveLocation);
    final showBottomBar = _shouldShowBottomBar(effectiveLocation);
    final t = context.watch<SettingsController>().strings;
    final media = MediaQuery.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final compact = media.size.height < 760 || media.size.width < 390;
    final barHeight = compact ? 70.0 : 78.0;
    final itemPadding = compact ? 6.0 : 8.0;
    final iconSize = compact ? 20.0 : 22.0;
    final labelFontSize = compact ? 9.5 : 11.0;
    final navSurface = isDark ? const Color(0xFF17181F) : Colors.white;
    final navBorder = isDark ? const Color(0xFF2A2C36) : AppTheme.borderLight;

    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: Column(
        children: [
          Expanded(child: child),
          if (showBottomBar)
            SafeArea(
              top: false,
              child: ColoredBox(
                color: navSurface,
                child: Container(
                  decoration: BoxDecoration(
                    color: navSurface,
                    border: Border(top: BorderSide(color: navBorder)),
                    boxShadow: isDark ? null : AppTheme.navShadow,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppTheme.mobileViewportMaxWidth,
                      ),
                      child: SizedBox(
                        height: barHeight,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              _BottomNavItem(
                                icon: Icons.menu_book_outlined,
                                selectedIcon: Icons.menu_book_rounded,
                                label: t['subjectsTab'],
                                selected: currentIndex == 0,
                                onTap: () => _goByIndex(context, 0),
                                iconSize: iconSize,
                                labelFontSize: labelFontSize,
                                itemPadding: itemPadding,
                              ),
                              _BottomNavItem(
                                icon: Icons.notifications_none_rounded,
                                selectedIcon: Icons.notifications_rounded,
                                label: t['remindersTab'],
                                selected: currentIndex == 1,
                                onTap: () => _goByIndex(context, 1),
                                iconSize: iconSize,
                                labelFontSize: labelFontSize,
                                itemPadding: itemPadding,
                              ),
                              _BottomNavItem(
                                icon: Icons.bar_chart_outlined,
                                selectedIcon: Icons.bar_chart_rounded,
                                label: t['resultsTab'],
                                selected: currentIndex == 2,
                                onTap: () => _goByIndex(context, 2),
                                iconSize: iconSize,
                                labelFontSize: labelFontSize,
                                itemPadding: itemPadding,
                              ),
                              _BottomNavItem(
                                icon: Icons.person_outline_rounded,
                                selectedIcon: Icons.person_rounded,
                                label: t['profileTab'],
                                selected: currentIndex == 3,
                                onTap: () => _goByIndex(context, 3),
                                iconSize: iconSize,
                                labelFontSize: labelFontSize,
                                itemPadding: itemPadding,
                              ),
                            ],
                          ),
                        ),
                      ),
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

// Виджет элемента нижнего меню (иконка + текст)
class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.iconSize,
    required this.labelFontSize,
    required this.itemPadding,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double iconSize;
  final double labelFontSize;
  final double itemPadding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final selectedBg = isDark
        ? const Color(0xFF24263A)
        : const Color(0xFFF1EDFF);
    final selectedBorder = isDark
        ? const Color(0xFF34364A)
        : const Color(0xFFE3DEFF);
    final inactiveColor = isDark
        ? const Color(0xFF8A90A5)
        : AppTheme.mutedSoftText;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.symmetric(vertical: itemPadding),
            decoration: BoxDecoration(
              color: selected ? selectedBg : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              border: selected ? Border.all(color: selectedBorder) : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  selected ? selectedIcon : icon,
                  color: selected ? AppTheme.primary : inactiveColor,
                  size: iconSize,
                ),
                SizedBox(height: itemPadding - 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: labelFontSize,
                    height: 1.0,
                    color: selected ? AppTheme.primary : inactiveColor,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
