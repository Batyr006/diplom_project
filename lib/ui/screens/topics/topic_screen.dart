import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../controllers/reminders/reminders_controller.dart';
import '../../../controllers/settings/settings_controller.dart';
import '../../../models/quiz_difficulty.dart';
import '../../../models/topic.dart';
import '../../../routes/routes.dart';
import '../../theme/app_responsive.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/app_layout.dart';
import '../../widgets/common/app_primitives.dart';
import '../../widgets/dashboard/dashboard_widgets.dart';

// Экран темы. Показывает заголовок темы и предлагает действия: Изучить (AI) или Пройти тест.
class TopicScreen extends StatelessWidget {
  const TopicScreen({
    super.key,
    required this.topic,
    required this.subjectTitle,
    required this.subjectId,
  });

  final Topic topic;
  final String subjectTitle;
  final String subjectId;

  // Главная функция отрисовки экрана темы
  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final language = settings.language;
    final t = settings.strings;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final adaptive = AppResponsiveLayout.of(
            context,
            width: constraints.maxWidth,
          );
          final horizontal = adaptive.horizontalPadding;

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        gradient: AppTheme.lessonGradient,
                      ),
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            horizontal,
                            12,
                            horizontal,
                            adaptive.floatingCardOverlap + 40,
                          ),
                          child: DashboardWidthClamp(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppHeaderActionButton(
                                  icon: Icons.arrow_back_rounded,
                                  onTap: () => context.pop(),
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  topic.title,
                                  maxLines: adaptive.titleMaxLines,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        height: 1.15,
                                        fontSize: adaptive.isCompact ? 28 : 34,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: horizontal,
                      right: horizontal,
                      bottom: -adaptive.floatingCardOverlap,
                      child: DashboardWidthClamp(
                        child: AppSurfaceCard(
                          radius: adaptive.largeRadius,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              AppIconBadge(
                                icon: Icons.psychology_alt_rounded,
                                size: 44,
                                iconSize: 24,
                                gradient: AppTheme.lessonGradient,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      language.pick(
                                        russian: 'Готовы изучать?',
                                        kazakh: 'Оқуға дайынсыз ба?',
                                        english: 'Ready to study?',
                                      ),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 18,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      language.pick(
                                        russian: 'Выберите действие',
                                        kazakh: 'Әрекетті таңдаңыз',
                                        english: 'Choose an action',
                                      ),
                                      style: TextStyle(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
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
              SliverToBoxAdapter(
                child: SizedBox(height: adaptive.floatingCardOverlap + 20),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontal),
                  child: DashboardWidthClamp(
                    child: Column(
                      children: [
                        _TopicActionCard(
                          adaptive: adaptive,
                          icon: Icons.auto_awesome_rounded,
                          iconBg: const Color(0xFFE8EBFF),
                          iconColor: const Color(0xFF4C66FF),
                          title: t['explainTopicAction'],
                          subtitle: language.pick(
                            russian: 'Получите AI-объяснение материала',
                            kazakh: 'Материалдың AI-түсіндірмесін алыңыз',
                            english: 'Get an AI explanation of the material',
                          ),
                          onTap: () {
                            context.push(
                              '${Routes.subjects}/$subjectId/${Routes.topic}/${Routes.topicExplain}',
                              extra: {
                                'topic': topic,
                                'subjectTitle': subjectTitle,
                                'subjectId': subjectId,
                              },
                            );
                          },
                        ),
                        SizedBox(height: adaptive.sectionGap),
                        _TopicActionCard(
                          adaptive: adaptive,
                          icon: Icons.play_circle_fill_rounded,
                          iconBg: Colors.white.withValues(alpha: 0.2),
                          iconColor: Colors.white,
                          title: t['startQuizAction'],
                          subtitle: language.pick(
                            russian: 'Проверьте свои знания',
                            kazakh: 'Біліміңізді тексеріңіз',
                            english: 'Check your knowledge',
                          ),
                          highlighted: true,
                          onTap: () async {
                            final remindersController = context
                                .read<RemindersController>();
                            if (!remindersController.canStartQuizForTopic(
                              topic.id,
                            )) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    remindersController.buildQuizLimitMessage(
                                      topic.id,
                                    ),
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }

                            final difficulty = await _showQuizDifficultyPicker(
                              context,
                            );
                            if (difficulty == null || !context.mounted) return;

                            context.push(
                              '${Routes.subjects}/$subjectId/${Routes.topic}/${Routes.topicQuiz}',
                              extra: {
                                'topic': topic,
                                'subjectTitle': subjectTitle,
                                'subjectId': subjectId,
                                'difficulty': difficulty.code,
                              },
                            );
                          },
                        ),
                        SizedBox(height: adaptive.sectionGap),
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(adaptive.compactCardPadding),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0F6FF),
                            borderRadius: BorderRadius.circular(
                              adaptive.mediumRadius,
                            ),
                            border: Border.all(color: const Color(0xFFD6E4FF)),
                          ),
                          child: Text(
                            language.pick(
                              russian:
                                  '💡 Совет: сначала изучите материал, затем пройдите тест для закрепления знаний',
                              kazakh:
                                  '💡 Кеңес: алдымен материалды оқып, кейін білімді бекіту үшін тесттен өтіңіз',
                              english:
                                  '💡 Tip: Study the material first, then take the quiz to reinforce your knowledge',
                            ),
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  height: 1.45,
                                  color: const Color(0xFF1849A9),
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(height: adaptive.sectionGap * 4),
              ),
            ],
          );
        },
      ),
    );
  }
}

Future<QuizDifficulty?> _showQuizDifficultyPicker(BuildContext context) {
  final settings = context.read<SettingsController>();
  final language = settings.language;
  final t = settings.strings;

  return showModalBottomSheet<QuizDifficulty>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      final adaptive = AppResponsiveLayout.of(context);
      return Padding(
        padding: EdgeInsets.fromLTRB(
          adaptive.horizontalPadding,
          adaptive.horizontalPadding,
          adaptive.horizontalPadding,
          adaptive.horizontalPadding + 8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t['chooseQuizLevel'],
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            SizedBox(height: adaptive.compactGap),
            for (final difficulty in QuizDifficulty.values)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.tune_rounded),
                title: Text(difficulty.localizedLabel(language)),
                subtitle: Text(difficulty.localizedPromptHint(language)),
                onTap: () => Navigator.of(context).pop(difficulty),
              ),
          ],
        ),
      );
    },
  );
}

// Карточка действия на экране темы (например, кнопка "Пройти тест")
class _TopicActionCard extends StatelessWidget {
  const _TopicActionCard({
    required this.adaptive,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.highlighted = false,
  });

  final AppResponsiveLayout adaptive;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w800,
      color: highlighted
          ? Colors.white
          : Theme.of(context).colorScheme.onSurface,
    );
    final subtitleStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
      color: highlighted
          ? Colors.white.withValues(alpha: 0.92)
          : Theme.of(context).colorScheme.onSurfaceVariant,
      height: 1.35,
    );

    final iconBadge = AppIconBadge(
      icon: icon,
      size: adaptive.iconBadgeSize + 6,
      iconSize: adaptive.iconBadgeIconSize + 4,
      backgroundColor: iconBg,
      foregroundColor: iconColor,
    );
    final chevron = Icon(
      Icons.chevron_right_rounded,
      color: highlighted
          ? Colors.white
          : Theme.of(context).colorScheme.onSurfaceVariant,
      size: 28,
    );

    final child = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        iconBadge,
        SizedBox(width: adaptive.compactGap + 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: titleStyle?.copyWith(fontSize: 20),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: subtitleStyle?.copyWith(fontSize: 15),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        chevron,
      ],
    );

    if (!highlighted) {
      return AppSurfaceCard(
        onTap: onTap,
        radius: adaptive.largeRadius,
        padding: EdgeInsets.all(adaptive.cardPadding + 4),
        child: child,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(adaptive.largeRadius),
        gradient: const LinearGradient(
          colors: [Color(0xFF00D177), Color(0xFF00B26B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2206C167),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(adaptive.largeRadius),
          child: Padding(
            padding: EdgeInsets.all(adaptive.cardPadding + 4),
            child: child,
          ),
        ),
      ),
    );
  }
}
