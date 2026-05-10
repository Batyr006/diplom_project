import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../controllers/results/results_controller.dart';
import '../../../controllers/settings/settings_controller.dart';
import '../../../controllers/subjects/subjects_controller.dart';
import '../../../controllers/topics/topics_controller.dart';
import '../../../models/subject.dart';
import '../../../models/topic_validation_result.dart';
import '../../../routes/routes.dart';
import '../../../services/ai/ai_subject_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/app_primitives.dart';
import '../../widgets/dashboard/dashboard_widgets.dart';
import '../../widgets/subjects/subject_card.dart';

// Главный экран приложения: Список предметов пользователя
class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  // Инициализация экрана: загружаем предметы и темы с бэкенда сразу при открытии
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final subjectsController = context.read<SubjectsController>();
    final topicsController = context.read<TopicsController>();
    await subjectsController.loadSubjects();
    if (!mounted) return;
    await topicsController.preloadTopicsForSubjects(
      subjectsController.subjects.map((item) => item.id).toList(),
    );
  }

  // Показывает всплывающее окно (Bottom Sheet) для добавления нового предмета
  void _tryOpenAddSubjectSheet() {
    final controller = context.read<SubjectsController>();
    final language = context.read<SettingsController>().language;
    final t = context.read<SettingsController>().strings;

    if (controller.hasReachedLimit) {
      _showMessage(
        context,
        language.pick(
          russian:
              'Можно добавить максимум ${SubjectsController.maxSubjects} предмета.',
          kazakh:
              'Ең көбі ${SubjectsController.maxSubjects} пән қосуға болады.',
          english:
              'You can add at most ${SubjectsController.maxSubjects} subjects.',
        ),
        isError: true,
      );
      return;
    }

    _showSubjectBottomSheet(
      context: context,
      title: t['newSubject'],
      onSubmit: (value) async {
        final resolvedTitle = await _resolveSubjectTitle(
          context: context,
          attemptedTitle: value,
        );
        if (resolvedTitle == null || !mounted) return false;

        final added = await context.read<SubjectsController>().addSubject(
          resolvedTitle,
        );
        if (!mounted) return false;

        if (added) {
          final normalized = resolvedTitle != value
              ? language.pick(
                  russian: ' Сохранили как «$resolvedTitle».',
                  kazakh: ' «$resolvedTitle» деп сақталды.',
                  english: ' Saved as "$resolvedTitle".',
                )
              : '';
          _showMessage(
            context,
            language.pick(
                  russian: 'Предмет добавлен.',
                  kazakh: 'Пән қосылды.',
                  english: 'Subject added.',
                ) +
                normalized,
          );
          await _loadData();
          return true;
        }

        _showMessage(
          context,
          language.pick(
            russian:
                'Не удалось добавить предмет. Проверь лимит, дубликаты и попробуй ещё раз.',
            kazakh:
                'Пәнді қосу мүмкін болмады. Лимитті және қайталануды тексеріп, қайта көріңіз.',
            english:
                'Could not add the subject. Check limits, duplicates, and try again.',
          ),
          isError: true,
        );
        return false;
      },
    );
  }

  // Главная функция отрисовки. Собирает весь экран по кусочкам.
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final settings = context.watch<SettingsController>();
    final language = settings.language;
    final topicsController = context.watch<TopicsController>();
    final completedTopicIds = context
        .watch<ResultsController>()
        .attempts
        .map((item) => item.topicId)
        .toSet();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontal = dashboardHorizontalPadding(constraints.maxWidth);

            return Consumer<SubjectsController>(
              builder: (context, controller, _) {
                if (controller.isLoading && controller.subjects.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (controller.error != null && controller.subjects.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        controller.error!,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colorScheme.error,
                        ),
                      ),
                    ),
                  );
                }

                final subjects = controller.subjects;

                return RefreshIndicator(
                  onRefresh: _loadData,
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            DashboardPageHeader(
                              minHeight: 230,
                              title: language.pick(
                                russian: 'Мои предметы',
                                kazakh: 'Менің пәндерім',
                                english: 'My subjects',
                              ),
                              subtitle:
                                  '${language.pick(russian: 'Всего предметов', kazakh: 'Барлық пәндер', english: 'Total subjects')}: ${controller.totalSubjects}',
                            ),
                            Positioned(
                              left: horizontal,
                              right: horizontal,
                              bottom: -44,
                              child: DashboardWidthClamp(
                                child: AppSurfaceCard(
                                  radius: 24,
                                  padding: const EdgeInsets.fromLTRB(
                                    18,
                                    18,
                                    18,
                                    18,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const AppIconBadge(
                                        icon: Icons.auto_awesome_outlined,
                                        size: 40,
                                        iconSize: 20,
                                        backgroundColor: Color(0xFFF3EEFF),
                                        foregroundColor: AppTheme.primary,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              language.pick(
                                                russian: 'AI готов помочь',
                                                kazakh: 'AI көмектесуге дайын',
                                                english: 'AI is ready to help',
                                              ),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              language.pick(
                                                russian:
                                                    'Выберите предмет и начните изучать темы с помощью ИИ',
                                                kazakh:
                                                    'Пәнді таңдап, AI көмегімен тақырыптарды оқуды бастаңыз',
                                                english:
                                                    'Choose a subject and start learning topics with AI',
                                              ),
                                              style: Theme.of(
                                                context,
                                              ).textTheme.bodyMedium,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      const AppIconBadge(
                                        icon: Icons.auto_stories_rounded,
                                        size: 38,
                                        iconSize: 18,
                                        backgroundColor: Color(0xFFF4F1FF),
                                        foregroundColor: AppTheme.primary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 86)),
                      if (subjects.isEmpty)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: _EmptyState(),
                        )
                      else
                        SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final subject = subjects[index];
                            final topics = topicsController.topicsBySubject(
                              subject.id,
                            );
                            final totalTopics = topics.length;
                            final completedTopics = topics
                                .where(
                                  (topic) =>
                                      completedTopicIds.contains(topic.id),
                                )
                                .length;

                            return Padding(
                              padding: EdgeInsets.fromLTRB(
                                horizontal,
                                0,
                                horizontal,
                                16,
                              ),
                              child: DashboardWidthClamp(
                                child: SubjectCard(
                                  subject: subject,
                                  totalTopics: totalTopics,
                                  completedTopics: completedTopics,
                                  accentColor: _subjectAccent(index),
                                  onTap: () => context.go(
                                    '${Routes.subjects}/${subject.id}',
                                  ),
                                  onEdit: () {
                                    _showSubjectBottomSheet(
                                      context: context,
                                      title: settings.strings['editSubject'],
                                      initialValue: subject.title,
                                      onSubmit: (value) async {
                                        final resolvedTitle =
                                            await _resolveSubjectTitle(
                                              context: context,
                                              attemptedTitle: value,
                                            );
                                        if (resolvedTitle == null ||
                                            !context.mounted) {
                                          return false;
                                        }

                                        final updated = await context
                                            .read<SubjectsController>()
                                            .updateSubject(
                                              subject.id,
                                              resolvedTitle,
                                            );
                                        if (!context.mounted) return false;

                                        if (updated) {
                                          final normalized =
                                              resolvedTitle != value
                                              ? language.pick(
                                                  russian:
                                                      ' Сохранили как «$resolvedTitle».',
                                                  kazakh:
                                                      ' «$resolvedTitle» деп сақталды.',
                                                  english:
                                                      ' Saved as "$resolvedTitle".',
                                                )
                                              : '';
                                          _showMessage(
                                            context,
                                            language.pick(
                                                  russian: 'Предмет обновлён.',
                                                  kazakh: 'Пән жаңартылды.',
                                                  english: 'Subject updated.',
                                                ) +
                                                normalized,
                                          );
                                          await _loadData();
                                          return true;
                                        }

                                        _showMessage(
                                          context,
                                          language.pick(
                                            russian:
                                                'Не удалось обновить предмет. Проверь дубликаты и попробуй ещё раз.',
                                            kazakh:
                                                'Пәнді жаңарту мүмкін болмады. Қайталануды тексеріп, қайта көріңіз.',
                                            english:
                                                'Could not update the subject. Check duplicates and try again.',
                                          ),
                                          isError: true,
                                        );
                                        return false;
                                      },
                                    );
                                  },
                                  onDelete: () =>
                                      _confirmDeleteSubject(context, subject),
                                ),
                              ),
                            );
                          }, childCount: subjects.length),
                        ),
                      const SliverToBoxAdapter(child: SizedBox(height: 110)),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: _AddSubjectFab(onPressed: _tryOpenAddSubjectSheet),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}

// Обращается к ИИ (AiSubjectService), чтобы проверить адекватность названия предмета
Future<String?> _resolveSubjectTitle({
  required BuildContext context,
  required String attemptedTitle,
}) async {
  final settings = context.read<SettingsController>();
  final language = settings.language;

  final result = await AiSubjectService().validateSubjectTitle(
    attemptedTitle,
    language: language,
  );
  if (!context.mounted) return null;
  final normalizedTitle = result.normalizedTitle.trim();
  final suggestions = _buildSuggestions(
    attemptedTitle: attemptedTitle,
    validationResult: result,
  );
  final inputChanged =
      normalizedTitle.isNotEmpty &&
      normalizedTitle.toLowerCase() != attemptedTitle.trim().toLowerCase();

  if (result.decision == TopicValidationDecision.invalid) {
    if (suggestions.isNotEmpty) {
      return _showSubjectSuggestionsDialog(
        context: context,
        attemptedTitle: attemptedTitle,
        reason: result.reason,
        suggestions: suggestions,
      );
    }

    _showMessage(
      context,
      result.reason ??
          language.pick(
            russian: 'Это не похоже на название учебного предмета.',
            kazakh: 'Бұл оқу пәнінің атауына ұқсамайды.',
            english: 'This does not look like an academic subject name.',
          ),
      isError: true,
    );
    return null;
  }

  if (result.requiresSuggestionChoice || inputChanged) {
    return _showSubjectSuggestionsDialog(
      context: context,
      attemptedTitle: attemptedTitle,
      reason: result.reason,
      suggestions: suggestions.isEmpty ? [normalizedTitle] : suggestions,
    );
  }

  return normalizedTitle;
}

List<String> _buildSuggestions({
  required String attemptedTitle,
  required TopicValidationResult validationResult,
}) {
  final suggestions = <String>[];
  final attemptedNormalized = attemptedTitle.trim().toLowerCase();

  void addSuggestion(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == attemptedNormalized) return;
    if (suggestions.any(
      (existing) => existing.toLowerCase() == trimmed.toLowerCase(),
    )) {
      return;
    }
    suggestions.add(trimmed);
  }

  addSuggestion(validationResult.normalizedTitle);
  for (final suggestion in validationResult.suggestions) {
    addSuggestion(suggestion);
    if (suggestions.length == 3) break;
  }

  return suggestions;
}

// Всплывающее окно со списком вариантов от ИИ (например: "Вы имели в виду: Математика?")
Future<String?> _showSubjectSuggestionsDialog({
  required BuildContext context,
  required String attemptedTitle,
  required List<String> suggestions,
  String? reason,
}) async {
  final t = context.read<SettingsController>().strings;

  return showDialog<String>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(t['didYouMean']),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${t['entered']}: "$attemptedTitle"'),
            if (reason != null && reason.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(reason),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(t['cancel']),
          ),
          for (final suggestion in suggestions)
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(suggestion),
              child: Text(suggestion),
            ),
        ],
      );
    },
  );
}

// Виджет, который показывается, когда у пользователя еще нет ни одного предмета (Пустой экран)
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final language = context.watch<SettingsController>().language;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: DashboardWidthClamp(
          child: AppSurfaceCard(
            radius: 28,
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.menu_book_outlined,
                  size: 64,
                  color: colorScheme.primary.withValues(alpha: 0.55),
                ),
                const SizedBox(height: 16),
                Text(
                  language.pick(
                    russian: 'Пока нет предметов',
                    kazakh: 'Әзірге пәндер жоқ',
                    english: 'No subjects yet',
                  ),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  language.pick(
                    russian:
                        'Создай первый предмет, например «Математика» или «История».',
                    kazakh:
                        'Бірінші пәнді қосыңыз, мысалы «Математика» немесе «Тарих».',
                    english:
                        'Create your first subject, for example "Mathematics" or "History".',
                  ),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Круглая кнопка "+" (Floating Action Button) для добавления нового предмета
class _AddSubjectFab extends StatelessWidget {
  const _AddSubjectFab({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.watch<SettingsController>().strings;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [AppTheme.primary, AppTheme.secondary],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x336C63FF),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: FloatingActionButton.extended(
        onPressed: onPressed,
        icon: const Icon(Icons.add),
        label: Text(t['newSubject']),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
    );
  }
}

// Универсальная функция, которая рисует "шторку" снизу экрана с полем ввода
Future<void> _showSubjectBottomSheet({
  required BuildContext context,
  required String title,
  String initialValue = '',
  required Future<bool> Function(String value) onSubmit,
}) async {
  final controller = TextEditingController(text: initialValue);
  final colorScheme = Theme.of(context).colorScheme;
  final t = context.read<SettingsController>().strings;
  bool isSubmitting = false;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          Future<void> submit() async {
            final trimmed = controller.text.trim();
            if (trimmed.isEmpty || isSubmitting) return;

            setSheetState(() => isSubmitting = true);
            final shouldClose = await onSubmit(trimmed);
            if (!sheetContext.mounted) return;

            if (shouldClose) {
              Navigator.of(sheetContext).pop();
              return;
            }

            setSheetState(() => isSubmitting = false);
          }

          return SingleChildScrollView(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom:
                  MediaQuery.of(sheetContext).viewInsets.bottom +
                  MediaQuery.of(sheetContext).padding.bottom +
                  16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: colorScheme.outline.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    title,
                    style: Theme.of(sheetContext).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  autofocus: true,
                  enabled: !isSubmitting,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => submit(),
                  decoration: InputDecoration(
                    labelText: t['subjectName'],
                    hintText: t['subjectNameHint'],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: isSubmitting ? null : submit,
                    child: Text(isSubmitting ? t['checking'] : t['save']),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      );
    },
  );
}

// Диалоговое окно для подтверждения удаления предмета
Future<void> _confirmDeleteSubject(
  BuildContext context,
  Subject subject,
) async {
  final language = context.read<SettingsController>().language;
  final t = context.read<SettingsController>().strings;

  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text(
          language.pick(
            russian: 'Удалить предмет?',
            kazakh: 'Пәнді жою керек пе?',
            english: 'Delete subject?',
          ),
        ),
        content: Text(
          language.pick(
            russian:
                'Сейчас удалим «${subject.title}». Позже к предмету будут привязаны темы, тесты и результаты.',
            kazakh:
                'Қазір «${subject.title}» жойылады. Кейін бұл пәнге тақырыптар, тесты и результаты.',
            english:
                '"${subject.title}" will be deleted now. Later this subject will also contain topics, quizzes, and results.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(t['cancel']),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(t['delete']),
          ),
        ],
      );
    },
  );

  if (result == true) {
    if (!context.mounted) return;
    await context.read<SubjectsController>().deleteSubject(subject.id);
  }
}

void _showMessage(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.red : Colors.green,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 110),
    ),
  );
}

Color _subjectAccent(int index) {
  const colors = [
    Color(0xFF377DFF),
    Color(0xFFB041FF),
    Color(0xFFFF6B00),
    Color(0xFF00C853),
  ];
  return colors[index % colors.length];
}
