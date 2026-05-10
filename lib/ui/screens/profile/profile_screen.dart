import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../controllers/auth/auth_controller.dart';
import '../../../controllers/reminders/reminders_controller.dart';
import '../../../controllers/results/results_controller.dart';
import '../../../controllers/settings/settings_controller.dart';
import '../../../controllers/subjects/subjects_controller.dart';
import '../../../controllers/topics/topics_controller.dart';
import '../../../models/app_language.dart';
import '../../../models/auth_session.dart';
import '../../../models/profile_local_data.dart';
import '../../../routes/routes.dart';
import '../../../services/profile/profile_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dashboard/dashboard_widgets.dart';
import 'profile_edit_screen.dart';

const List<_AvatarPreset> _avatarPresets = [
  _AvatarPreset(id: 'orbit', colors: [Color(0xFF5B5FF5), Color(0xFF9747FF)]),
  _AvatarPreset(id: 'leaf', colors: [Color(0xFF00A86B), Color(0xFF22C55E)]),
  _AvatarPreset(id: 'spark', colors: [Color(0xFFFF8A00), Color(0xFFFFB020)]),
  _AvatarPreset(id: 'nova', colors: [Color(0xFF377DFF), Color(0xFF6C63FF)]),
];

// Экран профиля пользователя. Показывает статистику, аватар и меню настроек.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ProfileService _profileService = ProfileService();

  Map<String, dynamic>? _profile;
  ProfileLocalData _localData = const ProfileLocalData.defaults();
  bool _loading = true;
  bool _processing = false;
  bool _openingEditProfile = false;

  // Инициализация экрана: загружаем данные профиля с сервера и из локального хранилища
  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final results = await Future.wait([
        _profileService.getMyProfile(),
        _profileService.getLocalProfileData(),
      ]);

      final profile = results[0] as Map<String, dynamic>?;
      final localData = results[1] as ProfileLocalData;

      final mergedLocalData = _profileService.localDataFromProfile(
        profile,
        localData,
      );

      if (!mounted) return;
      setState(() {
        _profile = profile;
        _localData = mergedLocalData;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      debugPrint('Error loading profile: $e');
    }
  }

  // Открывает экран редактирования профиля (где можно изменить имя)
  Future<void> _editProfile() async {
    if (_openingEditProfile) return;
    setState(() => _openingEditProfile = true);

    try {
      final updated = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const ProfileEditScreen()),
      );
      if (!mounted) return;
      if (updated == true) {
        await _loadProfile();
      }
    } catch (error) {
      debugPrint('Error opening profile editor: $error');
    } finally {
      if (mounted) {
        setState(() => _openingEditProfile = false);
      }
    }
  }

  // Открывает BottomSheet со списком аватаров для выбора
  Future<void> _changeAvatar() async {
    final language = context.read<SettingsController>().language;
    final presetId = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => _AvatarSheet(
        selectedId: _localData.avatarPresetId,
        language: language,
      ),
    );

    if (!mounted || presetId == null) return;
    final updatedLocalData = _localData.copyWith(
      avatarPresetId: presetId,
      clearCustomAvatarPath: true,
    );
    await _profileService.saveLocalProfileData(updatedLocalData);
    if (!mounted) return;
    setState(() => _localData = updatedLocalData);
  }

  // Выход из аккаунта. Очищает все локальные данные и возвращает на экран логина.
  Future<void> _signOut() async {
    final auth = AuthController.instance;
    setState(() => _processing = true);

    try {
      context.read<SubjectsController>().clearState();
      context.read<TopicsController>().clearState();
      context.read<RemindersController>().clearState();
      context.read<ResultsController>().clearState();
      await auth.signOut();
      if (!mounted) return;
      context.go(Routes.login);
    } catch (e) {
      if (!mounted) return;
      setState(() => _processing = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Ошибка выхода: $e')));
    }
  }

  String _rawFullName(AppUser? user) {
    final remoteName = (_profile?['full_name'] ?? '').toString().trim();
    if (remoteName.isNotEmpty) return remoteName;

    return user?.fullName?.trim() ?? '';
  }

  String _displayName(AppUser? user) {
    final rawName = _rawFullName(user);
    if (rawName.isNotEmpty) return rawName;

    final email = user?.email ?? '';
    if (email.contains('@')) {
      return email.split('@').first;
    }
    return 'Student';
  }

  // Главная функция отрисовки экрана профиля.
  @override
  Widget build(BuildContext context) {
    final auth = AuthController.instance;
    final user = auth.user;
    final settings = context.watch<SettingsController>();
    final language = settings.language;
    final t = settings.strings;
    final displayName = _displayName(user);
    final email = user?.email?.trim() ?? '';
    final role = user?.role ?? 'user';
    final isAdmin = role == 'admin' || role == 'superuser';
    final subjectCount = context.watch<SubjectsController>().totalSubjects;
    final attempts = context.watch<ResultsController>().attempts;
    final completedTopics = attempts.map((item) => item.topicId).toSet().length;
    final averageScore = attempts.isEmpty
        ? 0
        : (attempts.fold<int>(0, (sum, item) => sum + item.percent) /
                  attempts.length)
              .round();

    return Scaffold(
      backgroundColor: Theme.of(
        context,
      ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      body: Stack(
        children: [
          _loading
              ? const Center(child: CircularProgressIndicator())
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final horizontal = dashboardHorizontalPadding(
                      constraints.maxWidth,
                    );
                    final compactTopCard = constraints.maxWidth < 380;

                    return RefreshIndicator(
                      onRefresh: _loadProfile,
                      child: CustomScrollView(
                        physics: const BouncingScrollPhysics(),
                        slivers: [
                          SliverToBoxAdapter(
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                _ProfileHeroHeader(title: t['profileTitle']),
                                Positioned(
                                  left: horizontal,
                                  right: horizontal,
                                  bottom: -64,
                                  child: DashboardWidthClamp(
                                    child: DashboardCard(
                                      padding: const EdgeInsets.fromLTRB(
                                        20,
                                        20,
                                        20,
                                        18,
                                      ),
                                      radius: 28,
                                      child: Column(
                                        children: [
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Stack(
                                                clipBehavior: Clip.none,
                                                children: [
                                                  _AvatarView(
                                                    localData: _localData,
                                                    displayName: displayName,
                                                    size: compactTopCard
                                                        ? 70
                                                        : 76,
                                                  ),
                                                  Positioned(
                                                    right: -2,
                                                    bottom: -2,
                                                    child: Material(
                                                      color: Colors.transparent,
                                                      child: InkWell(
                                                        onTap: _changeAvatar,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              999,
                                                            ),
                                                        child: Ink(
                                                          width: 30,
                                                          height: 30,
                                                          decoration: BoxDecoration(
                                                            color: Theme.of(context)
                                                                .colorScheme
                                                                .primaryContainer,
                                                            shape:
                                                                BoxShape.circle,
                                                          ),
                                                          child: const Icon(
                                                            Icons
                                                                .camera_alt_outlined,
                                                            size: 16,
                                                            color: AppTheme
                                                                .primary,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(width: 18),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      displayName,
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .titleLarge
                                                          ?.copyWith(
                                                            fontWeight:
                                                                FontWeight.w900,
                                                            height: 1.1,
                                                          ),
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Text(
                                                      email.isEmpty
                                                          ? t['email']
                                                          : email,
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .bodyLarge
                                                          ?.copyWith(
                                                            color: Theme.of(context)
                                                                .colorScheme
                                                                .onSurfaceVariant,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                          ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 18),
                                          SizedBox(
                                            width: double.infinity,
                                            height: compactTopCard ? 52 : 54,
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(18),
                                                gradient:
                                                    AppTheme.brandGradient,
                                                boxShadow: const [
                                                  BoxShadow(
                                                    color: Color(0x336C63FF),
                                                    blurRadius: 18,
                                                    offset: Offset(0, 10),
                                                  ),
                                                ],
                                              ),
                                              child: FilledButton(
                                                onPressed: _openingEditProfile
                                                    ? null
                                                    : _editProfile,
                                                style: FilledButton.styleFrom(
                                                  backgroundColor:
                                                      Colors.transparent,
                                                  disabledBackgroundColor:
                                                      Colors.transparent,
                                                  shadowColor:
                                                      Colors.transparent,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          18,
                                                        ),
                                                  ),
                                                ),
                                                child: _openingEditProfile
                                                    ? const SizedBox(
                                                        width: 20,
                                                        height: 20,
                                                        child:
                                                            CircularProgressIndicator(
                                                              strokeWidth: 2.2,
                                                              color:
                                                                  Colors.white,
                                                            ),
                                                      )
                                                    : Text(t['editProfile']),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SliverToBoxAdapter(child: SizedBox(height: 84)),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: horizontal,
                              ),
                              child: DashboardWidthClamp(
                                child: DashboardCard(
                                  padding: const EdgeInsets.all(22),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        language.pick(
                                          russian: 'Статистика обучения',
                                          kazakh: 'Оқу статистикасы',
                                          english: 'Study statistics',
                                        ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w900,
                                            ),
                                      ),
                                      const SizedBox(height: 20),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _StatItem(
                                              icon: Icons.menu_book_rounded,
                                              iconBg: Theme.of(
                                                context,
                                              ).colorScheme.primaryContainer,
                                              iconColor: Theme.of(
                                                context,
                                              ).colorScheme.primary,
                                              value: '$subjectCount',
                                              label: language.pick(
                                                russian: 'Предметов',
                                                kazakh: 'Пән',
                                                english: 'Subjects',
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: _StatItem(
                                              icon: Icons.gps_fixed_rounded,
                                              iconBg: const Color(0xFFDCFCE7),
                                              iconColor: const Color(
                                                0xFF16B364,
                                              ),
                                              value: '$completedTopics',
                                              label: language.pick(
                                                russian: 'Тем пройдено',
                                                kazakh: 'Тақырып өтті',
                                                english: 'Completed',
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: _StatItem(
                                              icon: Icons.emoji_events_outlined,
                                              iconBg: const Color(0xFFFFF0C2),
                                              iconColor: const Color(
                                                0xFFE3A008,
                                              ),
                                              value: '$averageScore%',
                                              label: language.pick(
                                                russian: 'Средний балл',
                                                kazakh: 'Орташа балл',
                                                english: 'Average',
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SliverToBoxAdapter(child: SizedBox(height: 16)),
                          // ── Аналитика успеваемости ──
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: horizontal,
                              ),
                              child: DashboardWidthClamp(
                                child: _ProfileActionTile(
                                  icon: Icons.trending_up_rounded,
                                  iconColor: const Color(0xFFFF4081),
                                  iconBg: const Color(0xFFFFE0EB),
                                  title: language.pick(
                                    russian: 'Аналитика успеваемости',
                                    kazakh: 'Үлгерім аналитикасы',
                                    english: 'Performance analytics',
                                  ),
                                  subtitle: language.pick(
                                    russian: 'Сильные и слабые темы',
                                    kazakh: 'Күшті және әлсіз тақырыптар',
                                    english: 'Strong and weak topics',
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Color(0xFF98A2B3),
                                  ),
                                  onTap: () => context.push(Routes.analytics),
                                ),
                              ),
                            ),
                          ),
                          const SliverToBoxAdapter(child: SizedBox(height: 14)),
                          // ── Библиотека Syllabus ──
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: horizontal,
                              ),
                              child: DashboardWidthClamp(
                                child: _ProfileActionTile(
                                  icon: Icons.leaderboard_rounded,
                                  iconColor: const Color(0xFF6C63FF),
                                  iconBg: const Color(0xFFF0EAFE),
                                  title: language.pick(
                                    russian: 'Библиотека Syllabus',
                                    kazakh: 'Syllabus кітапханасы',
                                    english: 'Syllabus library',
                                  ),
                                  subtitle: language.pick(
                                    russian: 'Загруженные программы',
                                    kazakh: 'Жүктелген бағдарламалар',
                                    english: 'Uploaded syllabi',
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Color(0xFF98A2B3),
                                  ),
                                  onTap: () =>
                                      context.push(Routes.syllabusLibrary),
                                ),
                              ),
                            ),
                          ),
                          const SliverToBoxAdapter(child: SizedBox(height: 14)),
                          // ── Админ Панель ──
                          if (isAdmin) ...[
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: horizontal,
                                ),
                                child: DashboardWidthClamp(
                                  child: _ProfileActionTile(
                                    icon: Icons.admin_panel_settings_rounded,
                                    iconColor: const Color(0xFFE3A008),
                                    iconBg: const Color(0xFFFFF0C2),
                                    title: language.pick(
                                      russian: 'Админ-панель',
                                      kazakh: 'Әкімші тақтасы',
                                      english: 'Admin Panel',
                                    ),
                                    subtitle: language.pick(
                                      russian: 'Управление пользователями',
                                      kazakh: 'Пайдаланушыларды басқару',
                                      english: 'User management',
                                    ),
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                      color: Color(0xFF98A2B3),
                                    ),
                                    onTap: () => context.push(Routes.admin),
                                  ),
                                ),
                              ),
                            ),
                            const SliverToBoxAdapter(
                              child: SizedBox(height: 14),
                            ),
                          ],
                          // ── Настройки ──
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: horizontal,
                              ),
                              child: DashboardWidthClamp(
                                child: _ProfileActionTile(
                                  icon: Icons.settings_rounded,
                                  iconColor: const Color(0xFF667085),
                                  iconBg: const Color(0xFFF5F5F8),
                                  title: t['settingsTitle'],
                                  subtitle: t['settingsHint'],
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Color(0xFF98A2B3),
                                  ),
                                  onTap: () => context.push(Routes.settings),
                                ),
                              ),
                            ),
                          ),
                          const SliverToBoxAdapter(child: SizedBox(height: 14)),
                          // ── Выйти ──
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: horizontal,
                              ),
                              child: DashboardWidthClamp(
                                child: _ProfileActionTile(
                                  icon: Icons.logout_rounded,
                                  iconColor: const Color(0xFFF04438),
                                  iconBg: const Color(0xFFFFF1F3),
                                  title: t['signOut'],
                                  subtitle: language.pick(
                                    russian: 'Выход из аккаунта',
                                    kazakh: 'Аккаунттан шығу',
                                    english: 'Sign out of your account',
                                  ),
                                  titleColor: const Color(0xFFF04438),
                                  onTap: _signOut,
                                ),
                              ),
                            ),
                          ),
                          const SliverToBoxAdapter(child: SizedBox(height: 28)),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: horizontal,
                              ),
                              child: DashboardWidthClamp(
                                child: Column(
                                  children: [
                                    Text(
                                      'AI Study App v1.0.0',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            color: const Color(0xFF667085),
                                            fontWeight: FontWeight.w500,
                                          ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      language.pick(
                                        russian:
                                            'Учись умнее с искусственным интеллектом',
                                        kazakh:
                                            'Жасанды интеллектпен тиімдірек оқыңыз',
                                        english:
                                            'Study smarter with artificial intelligence',
                                      ),
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: const Color(0xFF98A2B3),
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SliverToBoxAdapter(
                            child: SizedBox(height: 120),
                          ),
                        ],
                      ),
                    );
                  },
                ),
          if (_processing)
            Container(
              color: Colors.black26,
              child: const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: CircularProgressIndicator(),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// Виджет для отдельного элемента статистики (например, кружок с иконкой и текстом "Средний балл")
class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: iconColor),
        ),
        const SizedBox(height: 12),
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

// Верхняя часть экрана (Hero Header), содержащая градиентный фон и заголовок
class _ProfileHeroHeader extends StatelessWidget {
  const _ProfileHeroHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 312),
      decoration: const BoxDecoration(gradient: AppTheme.brandGradient),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(26, 116, 26, 122),
          child: DashboardWidthClamp(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Кнопка в виде карточки со стрелочкой (используется для переходов в Админку, Настройки и т.д.)
class _ProfileActionTile extends StatelessWidget {
  const _ProfileActionTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
    this.titleColor,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final trailingWidgets = trailing == null
        ? const <Widget>[]
        : <Widget>[trailing!];

    return DashboardCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: iconColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          ...trailingWidgets,
        ],
      ),
    );
  }
}

class _AvatarSheet extends StatelessWidget {
  const _AvatarSheet({required this.selectedId, required this.language});

  final String selectedId;
  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              language.pick(
                russian: 'Выберите аватар',
                kazakh: 'Аватар таңдаңыз',
                english: 'Choose avatar',
              ),
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _avatarPresets.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.92,
              ),
              itemBuilder: (context, index) {
                final preset = _avatarPresets[index];
                final selected = selectedId == preset.id;

                return InkWell(
                  onTap: () => Navigator.of(context).pop(preset.id),
                  borderRadius: BorderRadius.circular(20),
                  child: Column(
                    children: [
                      Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: preset.colors,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          border: selected
                              ? Border.all(color: AppTheme.primary, width: 3)
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.person_rounded,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        preset.id,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarView extends StatelessWidget {
  const _AvatarView({
    required this.localData,
    required this.displayName,
    required this.size,
  });

  final ProfileLocalData localData;
  final String displayName;
  final double size;

  @override
  Widget build(BuildContext context) {
    final customPath = localData.customAvatarPath;
    if (customPath != null && customPath.trim().isNotEmpty) {
      if (customPath.startsWith('http://') ||
          customPath.startsWith('https://')) {
        return ClipOval(
          child: Image.network(
            customPath,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return _PresetAvatarCircle(
                preset: _presetById(localData.avatarPresetId),
                displayName: displayName,
                size: size,
              );
            },
          ),
        );
      }

      final file = File(customPath);
      if (file.existsSync()) {
        return ClipOval(
          child: Image.file(file, width: size, height: size, fit: BoxFit.cover),
        );
      }
    }

    return _PresetAvatarCircle(
      preset: _presetById(localData.avatarPresetId),
      displayName: displayName,
      size: size,
    );
  }
}

class _PresetAvatarCircle extends StatelessWidget {
  const _PresetAvatarCircle({
    required this.preset,
    required this.displayName,
    required this.size,
  });

  final _AvatarPreset preset;
  final String displayName;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: preset.colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        _initials(displayName),
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _AvatarPreset {
  const _AvatarPreset({required this.id, required this.colors});

  final String id;
  final List<Color> colors;
}

_AvatarPreset _presetById(String id) {
  return _avatarPresets.firstWhere(
    (item) => item.id == id,
    orElse: () => _avatarPresets.first,
  );
}

String _initials(String displayName) {
  final words = displayName
      .trim()
      .split(RegExp(r'\s+'))
      .where((item) => item.isNotEmpty)
      .take(2)
      .toList();

  if (words.isEmpty) return 'SA';
  return words.map((item) => item.substring(0, 1).toUpperCase()).join();
}
