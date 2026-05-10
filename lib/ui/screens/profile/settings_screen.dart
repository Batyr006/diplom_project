import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../controllers/settings/settings_controller.dart';
import '../../../models/app_language.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/app_layout.dart';

// Экран настроек. Здесь можно изменить язык приложения, тему (светлая/темная) или выйти из аккаунта.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late AppLanguage _selectedLanguage;
  late ThemeMode _selectedThemeMode;
  late bool _notificationsEnabled;
  bool _hasChanges = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsController>();
    _selectedLanguage = settings.language;
    _selectedThemeMode = settings.themeMode;
    _notificationsEnabled = settings.notificationsEnabled;
  }

  void _checkChanges() {
    final settings = context.read<SettingsController>();
    setState(() {
      _hasChanges =
          _selectedLanguage != settings.language ||
          _selectedThemeMode != settings.themeMode ||
          _notificationsEnabled != settings.notificationsEnabled;
    });
  }

  Future<void> _applyLanguage(AppLanguage value) async {
    setState(() {
      _selectedLanguage = value;
      _saving = true;
    });
    await context.read<SettingsController>().updateLanguage(value);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _hasChanges =
          _notificationsEnabled !=
          context.read<SettingsController>().notificationsEnabled;
    });
  }

  Future<void> _applyThemeMode(ThemeMode value) async {
    setState(() {
      _selectedThemeMode = value;
      _saving = true;
    });
    await context.read<SettingsController>().updateThemeMode(value);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _hasChanges =
          _notificationsEnabled !=
          context.read<SettingsController>().notificationsEnabled;
    });
  }

  Future<void> _saveChanges() async {
    final settings = context.read<SettingsController>();
    setState(() => _saving = true);

    await settings.updateLanguage(_selectedLanguage);
    await settings.updateThemeMode(_selectedThemeMode);
    await settings.updateNotifications(_notificationsEnabled);

    if (!mounted) return;
    setState(() {
      _selectedLanguage = settings.language;
      _selectedThemeMode = settings.themeMode;
      _notificationsEnabled = settings.notificationsEnabled;
      _hasChanges = false;
      _saving = false;
    });

    final language = _selectedLanguage;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          language.pick(
            russian: 'Настройки сохранены',
            kazakh: 'Параметрлер сақталды',
            english: 'Settings saved',
          ),
        ),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final language = _selectedLanguage;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      body: Column(
        children: [
          // ── Gradient Header ──
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(gradient: AppTheme.brandGradient),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppHeaderActionButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => context.pop(),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      language.pick(
                        russian: 'Настройки',
                        kazakh: 'Параметрлер',
                        english: 'Settings',
                      ),
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      language.pick(
                        russian: 'Персонализируйте приложение',
                        kazakh: 'Қолданбаны жекелендіріңіз',
                        english: 'Personalize the application',
                      ),
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.white.withValues(alpha: 0.92),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Scrollable Content ──
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              physics: const BouncingScrollPhysics(),
              children: [
                // ── Language Section ──
                _SettingsCard(
                  title: language.pick(
                    russian: 'Язык интерфейса',
                    kazakh: 'Интерфейс тілі',
                    english: 'Interface language',
                  ),
                  child: Column(
                    children: AppLanguage.values.map((lang) {
                      final isSelected = lang == _selectedLanguage;
                      return _SelectableOptionTile(
                        label: lang.nativeLabel,
                        isSelected: isSelected,
                        onTap: () => _applyLanguage(lang),
                        isLast: lang == AppLanguage.values.last,
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 18),

                // ── Theme Section ──
                _SettingsCard(
                  title: language.pick(
                    russian: 'Тема оформления',
                    kazakh: 'Безендіру тақырыбы',
                    english: 'App theme',
                  ),
                  child: Column(
                    children: [
                      _SelectableOptionTile(
                        label: language.pick(
                          russian: 'Светлая',
                          kazakh: 'Жарық',
                          english: 'Light',
                        ),
                        isSelected: _selectedThemeMode == ThemeMode.light,
                        onTap: () => _applyThemeMode(ThemeMode.light),
                      ),
                      _SelectableOptionTile(
                        label: language.pick(
                          russian: 'Темная',
                          kazakh: 'Қараңғы',
                          english: 'Dark',
                        ),
                        isSelected: _selectedThemeMode == ThemeMode.dark,
                        onTap: () => _applyThemeMode(ThemeMode.dark),
                      ),
                      _SelectableOptionTile(
                        label: language.pick(
                          russian: 'Системная',
                          kazakh: 'Жүйелік',
                          english: 'System',
                        ),
                        isSelected: _selectedThemeMode == ThemeMode.system,
                        onTap: () => _applyThemeMode(ThemeMode.system),
                        isLast: true,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // ── Notifications Section ──
                _SettingsCard(
                  title: language.pick(
                    russian: 'Уведомления',
                    kazakh: 'Хабарландырулар',
                    english: 'Notifications',
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            language.pick(
                              russian: 'Напоминания о повторении',
                              kazakh: 'Қайталау туралы еске салу',
                              english: 'Repetition reminders',
                            ),
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurface,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ),
                        Switch.adaptive(
                          value: _notificationsEnabled,
                          activeThumbColor: AppTheme.primary,
                          onChanged: (value) {
                            setState(() => _notificationsEnabled = value);
                            _checkChanges();
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                // ── Save Button ──
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: LinearGradient(
                      colors: _hasChanges
                          ? const [AppTheme.primary, AppTheme.secondary]
                          : const [Color(0xFFC7C4F3), Color(0xFFD7C1EC)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    boxShadow: _hasChanges
                        ? const [
                            BoxShadow(
                              color: Color(0x336C63FF),
                              blurRadius: 18,
                              offset: Offset(0, 10),
                            ),
                          ]
                        : null,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _hasChanges && !_saving ? _saveChanges : null,
                        borderRadius: BorderRadius.circular(18),
                        child: Center(
                          child: _saving
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : Text(
                                  language.pick(
                                    russian: 'Сохранить изменения',
                                    kazakh: 'Өзгерістерді сақтау',
                                    english: 'Save changes',
                                  ),
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.1)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A223B7A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _SelectableOptionTile extends StatelessWidget {
  const _SelectableOptionTile({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.isLast = false,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isSelected ? AppTheme.primary.withValues(alpha: 0.1) : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? AppTheme.primary : Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: isSelected
                          ? AppTheme.primary
                          : Theme.of(context).colorScheme.onSurface,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
                if (isSelected)
                  Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.primary,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (!isLast) const SizedBox(height: 10),
      ],
    );
  }
}
