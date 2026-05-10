import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../controllers/results/results_controller.dart';
import '../../../controllers/settings/settings_controller.dart';
import '../../../controllers/subjects/subjects_controller.dart';
import '../../../controllers/topics/topics_controller.dart';
import '../../../models/subject.dart';
import '../../../routes/routes.dart';
import '../../theme/app_responsive.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/app_layout.dart';
import '../../widgets/common/app_primitives.dart';
import '../../widgets/dashboard/dashboard_widgets.dart';
import '../topics/topics_screen.dart';

// Экран деталей предмета. Показывает список тем (Topics) внутри выбранного предмета.
class SubjectDetailsScreen extends StatefulWidget {
  const SubjectDetailsScreen({
    super.key,
    required this.subjectId,
    this.loadOnInit = true,
  });

  final String subjectId;
  final bool loadOnInit;

  @override
  State<SubjectDetailsScreen> createState() => _SubjectDetailsScreenState();
}

class _SubjectDetailsScreenState extends State<SubjectDetailsScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.loadOnInit) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<TopicsController>().loadTopicsForSubject(widget.subjectId);
      });
    }
  }

  Future<void> _reload() async {
    await context.read<TopicsController>().loadTopicsForSubject(
      widget.subjectId,
    );
  }

  void _openAddTopicFlow(Subject subject) {
    showCreateTopicFlow(
      context: context,
      subjectId: subject.id,
      subjectTitle: subject.title,
    );
  }

  void _openSyllabusImport(Subject subject) {
    context.push(
      '${Routes.subjects}/${subject.id}/${Routes.syllabusImport}',
      extra: {'subjectTitle': subject.title},
    );
  }

  @override
  Widget build(BuildContext context) {
    final subjectsController = context.watch<SubjectsController>();
    final subject = subjectsController.getById(widget.subjectId);
    final topicsController = context.watch<TopicsController>();
    final settings = context.watch<SettingsController>();
    final language = settings.language;
    final t = settings.strings;

    if (subject == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            language.pick(
              russian: 'Предмет не найден',
              kazakh: 'Пән табылмады',
              english: 'Subject not found',
            ),
          ),
        ),
        body: Center(
          child: Text(
            language.pick(
              russian: 'Такого предмета больше нет.',
              kazakh: 'Мұндай пән енді жоқ.',
              english: 'This subject no longer exists.',
            ),
          ),
        ),
      );
    }

    final topics = topicsController.topicsBySubject(subject.id);
    final completedTopicIds = context
        .watch<ResultsController>()
        .attempts
        .map((item) => item.topicId)
        .toSet();
    final completedCount = topics
        .where((topic) => completedTopicIds.contains(topic.id))
        .length;
    final hasReachedTopicLimit = topicsController.hasReachedLimitForSubject(
      subject.id,
    );

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final adaptive = AppResponsiveLayout.of(
            context,
            width: constraints.maxWidth,
          );
          final horizontal = adaptive.horizontalPadding;

          return RefreshIndicator(
            onRefresh: _reload,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SubjectHeader(
                  adaptive: adaptive,
                  horizontal: horizontal,
                  subjectTitle: subject.title,
                  progressLabel: language.pick(
                    russian:
                        '$completedCount из ${topics.length} тем завершено',
                    kazakh:
                        '${topics.length} тақырыптың $completedCount-і аяқталды',
                    english:
                        '$completedCount of ${topics.length} topics completed',
                  ),
                  onBack: () => context.pop(),
                  onImport: () => _openSyllabusImport(subject),
                  importTitle: t['uploadSyllabus'],
                  importSubtitle: language.pick(
                    russian: 'Импорт тем из документа',
                    kazakh: 'Құжаттан тақырыптарды импорттау',
                    english: 'Import topics from a document',
                  ),
                ),
                SizedBox(height: adaptive.floatingCardOverlap + 18),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontal,
                    0,
                    horizontal,
                    adaptive.compactGap,
                  ),
                  child: DashboardWidthClamp(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: _SectionTitle(
                            language: language,
                            count: completedCount,
                            total: topics.length,
                          ),
                        ),
                        const SizedBox(width: 12),
                        _CircleActionButton(
                          icon: Icons.add_rounded,
                          enabled: !hasReachedTopicLimit,
                          size: adaptive.circleButtonSize,
                          onTap: () => _openAddTopicFlow(subject),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      if (topicsController.isLoading && topics.isEmpty) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (topicsController.error != null && topics.isEmpty) {
                        return Padding(
                          padding: EdgeInsets.symmetric(horizontal: horizontal),
                          child: DashboardWidthClamp(
                            child: AppSurfaceCard(
                              radius: adaptive.largeRadius,
                              child: Text(
                                topicsController.error!,
                                style: Theme.of(context).textTheme.bodyLarge
                                    ?.copyWith(color: Colors.red),
                              ),
                            ),
                          ),
                        );
                      }

                      return TopicsScreen(
                        subjectId: subject.id,
                        subjectTitle: subject.title,
                        completedTopicIds: completedTopicIds,
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({this.language, this.count, this.total});

  final dynamic language;
  final int? count;
  final int? total;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final resolvedLanguage = language ?? settings.language;

    final title = resolvedLanguage.pick(
      russian: 'Темы',
      kazakh: 'Тақырыптар',
      english: 'Topics',
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w900,
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 22,
          ),
        ),
        if (count != null && total != null) ...[
          const SizedBox(width: 10),
          Text(
            '$count/$total',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.primary.withValues(alpha: 0.6),
            ),
          ),
        ],
      ],
    );
  }
}

class _SubjectHeader extends StatelessWidget {
  const _SubjectHeader({
    required this.adaptive,
    required this.horizontal,
    required this.subjectTitle,
    required this.progressLabel,
    required this.onBack,
    required this.onImport,
    required this.importTitle,
    required this.importSubtitle,
  });

  final AppResponsiveLayout adaptive;
  final double horizontal;
  final String subjectTitle;
  final String progressLabel;
  final VoidCallback onBack;
  final VoidCallback onImport;
  final String importTitle;
  final String importSubtitle;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF2E75FF), Color(0xFF1B62F3)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                horizontal,
                12,
                horizontal,
                adaptive.floatingCardOverlap + 34,
              ),
              child: DashboardWidthClamp(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppHeaderActionButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: onBack,
                    ),
                    SizedBox(height: adaptive.sectionGap),
                    Text(
                      subjectTitle,
                      maxLines: adaptive.titleMaxLines,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    SizedBox(height: adaptive.compactGap),
                    Text(
                      progressLabel,
                      maxLines: adaptive.subtitleMaxLines,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontWeight: FontWeight.w500,
                        height: 1.35,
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
              onTap: onImport,
              radius: adaptive.largeRadius,
              padding: EdgeInsets.all(adaptive.compactCardPadding),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppIconBadge(
                    icon: Icons.file_upload_outlined,
                    size: adaptive.iconBadgeSize,
                    iconSize: adaptive.iconBadgeIconSize,
                    backgroundColor: const Color(0xFFE8EBFF),
                    foregroundColor: const Color(0xFF4C66FF),
                  ),
                  SizedBox(width: adaptive.compactGap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          importTitle,
                          maxLines: adaptive.titleMaxLines,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          importSubtitle,
                          maxLines: adaptive.subtitleMaxLines,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                height: 1.35,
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
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  const _CircleActionButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
    required this.size,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: Icon(icon, color: AppTheme.primary),
          ),
        ),
      ),
    );
  }
}
