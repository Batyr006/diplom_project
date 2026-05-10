import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../controllers/settings/settings_controller.dart';
import '../../../controllers/topics/topics_controller.dart';
import '../../../models/topic.dart';
import '../../../models/topic_validation_result.dart';
import '../../../routes/routes.dart';
import '../../../services/ai/ai_topic_service.dart';
import '../../theme/app_responsive.dart';
import '../../widgets/common/app_primitives.dart';
import '../../widgets/dashboard/dashboard_widgets.dart';

// Главный экран со списком тем (Topics) для конкретного предмета
class TopicsScreen extends StatelessWidget {
  const TopicsScreen({
    super.key,
    required this.subjectId,
    required this.subjectTitle,
    this.completedTopicIds = const <String>{},
  });

  final String subjectId;
  final String subjectTitle;
  final Set<String> completedTopicIds;

  @override
  Widget build(BuildContext context) {
    final topicsController = context.watch<TopicsController>();
    final topics = topicsController.topicsBySubject(subjectId);

    return LayoutBuilder(
      builder: (context, constraints) {
        final adaptive = AppResponsiveLayout.of(
          context,
          width: constraints.maxWidth,
        );
        final horizontal = adaptive.horizontalPadding;

        if (topics.isEmpty) {
          return _TopicsEmptyState(adaptive: adaptive);
        }

        // Основной список (ListView), рисует карточки тем одну за другой
        return ListView.separated(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(horizontal, 4, horizontal, 120),
          itemCount: topics.length,
          separatorBuilder: (_, _) => SizedBox(height: adaptive.compactGap),
          itemBuilder: (context, index) {
            final topic = topics[index];
            return DashboardWidthClamp(
              child: _TopicTile(
                adaptive: adaptive,
                topic: topic,
                isCompleted: completedTopicIds.contains(topic.id),
                onTap: () {
                  context.push(
                    '${Routes.subjects}/$subjectId/${Routes.topic}',
                    extra: {
                      'topic': topic,
                      'subjectTitle': subjectTitle,
                      'subjectId': subjectId,
                    },
                  );
                },
                onEdit: () {
                  showEditTopicFlow(
                    context: context,
                    subjectId: subjectId,
                    subjectTitle: subjectTitle,
                    topic: topic,
                  );
                },
                onDelete: () {
                  _confirmDeleteTopic(context, topic);
                },
              ),
            );
          },
        );
      },
    );
  }
}

// Показывает всплывающее меню (Bottom Sheet) для создания новой темы.
// Срабатывает при нажатии на кнопку "+" на экране предметов/тем.
Future<void> showCreateTopicFlow({
  required BuildContext context,
  required String subjectId,
  required String subjectTitle,
}) async {
  final topicsController = context.read<TopicsController>();
  final language = context.read<SettingsController>().language;
  final t = context.read<SettingsController>().strings;

  if (topicsController.hasReachedLimitForSubject(subjectId)) {
    _showTopicMessage(
      context,
      language.pick(
        russian:
            'Можно добавить максимум ${TopicsController.maxTopicsPerSubject} темы в один предмет.',
        kazakh:
            'Бір пәнге ең көбі ${TopicsController.maxTopicsPerSubject} тақырып қосуға болады.',
        english:
            'You can add at most ${TopicsController.maxTopicsPerSubject} topics to one subject.',
      ),
      isError: true,
    );
    return;
  }

  await _showTopicBottomSheet(
    context: context,
    title: t['newTopic'],
    onSubmit: (value) async {
      final resolvedTitle = await _resolveTopicTitle(
        context: context,
        subjectTitle: subjectTitle,
        attemptedTitle: value,
      );
      if (resolvedTitle == null) return false;
      if (!context.mounted) return false;

      if (context.read<TopicsController>().hasDuplicateTitle(
        subjectId: subjectId,
        title: resolvedTitle,
      )) {
        _showTopicMessage(
          context,
          language.pick(
            russian: 'Тема "$resolvedTitle" уже существует в этом предмете.',
            kazakh: '"$resolvedTitle" тақырыбы бұл пәнде бұрыннан бар.',
            english:
                'The topic "$resolvedTitle" already exists in this subject.',
          ),
          isError: true,
        );
        return false;
      }

      final added = await context.read<TopicsController>().addTopic(
        subjectId: subjectId,
        title: resolvedTitle,
      );
      if (!context.mounted) return false;

      if (added) {
        final normalized = resolvedTitle != value
            ? language.pick(
                russian: ' Сохранили как "$resolvedTitle".',
                kazakh: ' "$resolvedTitle" деп сақталды.',
                english: ' Saved as "$resolvedTitle".',
              )
            : '';
        _showTopicMessage(
          context,
          language.pick(
                russian: 'Тема добавлена.',
                kazakh: 'Тақырып қосылды.',
                english: 'Topic added.',
              ) +
              normalized,
        );
        return true;
      }

      _showTopicMessage(
        context,
        language.pick(
          russian: 'Не удалось добавить тему.',
          kazakh: 'Тақырыпты қосу мүмкін болмады.',
          english: 'Could not add the topic.',
        ),
        isError: true,
      );
      return false;
    },
  );
}

// Показывает всплывающее меню для редактирования (изменения названия) уже существующей темы
Future<void> showEditTopicFlow({
  required BuildContext context,
  required String subjectId,
  required String subjectTitle,
  required Topic topic,
}) async {
  final language = context.read<SettingsController>().language;
  final t = context.read<SettingsController>().strings;

  await _showTopicBottomSheet(
    context: context,
    title: t['editTopic'],
    initialValue: topic.title,
    onSubmit: (value) async {
      final resolvedTitle = await _resolveTopicTitle(
        context: context,
        subjectTitle: subjectTitle,
        attemptedTitle: value,
      );
      if (resolvedTitle == null) return false;
      if (!context.mounted) return false;

      if (context.read<TopicsController>().hasDuplicateTitle(
        subjectId: subjectId,
        title: resolvedTitle,
        excludingTopicId: topic.id,
      )) {
        _showTopicMessage(
          context,
          language.pick(
            russian: 'Тема "$resolvedTitle" уже существует в этом предмете.',
            kazakh: '"$resolvedTitle" тақырыбы бұл пәнде бұрыннан бар.',
            english:
                'The topic "$resolvedTitle" already exists in this subject.',
          ),
          isError: true,
        );
        return false;
      }

      final updated = await context.read<TopicsController>().updateTopic(
        topicId: topic.id,
        newTitle: resolvedTitle,
      );
      if (!context.mounted) return false;

      if (updated) {
        final normalized = resolvedTitle != value
            ? language.pick(
                russian: ' Сохранили как "$resolvedTitle".',
                kazakh: ' "$resolvedTitle" деп сақталды.',
                english: ' Saved as "$resolvedTitle".',
              )
            : '';
        _showTopicMessage(
          context,
          language.pick(
                russian: 'Тема обновлена.',
                kazakh: 'Тақырып жаңартылды.',
                english: 'Topic updated.',
              ) +
              normalized,
        );
        return true;
      }

      _showTopicMessage(
        context,
        language.pick(
          russian: 'Не удалось обновить тему.',
          kazakh: 'Тақырыпты жаңарту мүмкін болмады.',
          english: 'Could not update the topic.',
        ),
        isError: true,
      );
      return false;
    },
  );
}

// Обращается к ИИ (AiTopicService), чтобы проверить, правильно ли пользователь назвал тему,
// и не написал ли он бессмыслицу (валидация названия темы)
Future<String?> _resolveTopicTitle({
  required BuildContext context,
  required String subjectTitle,
  required String attemptedTitle,
}) async {
  final language = context.read<SettingsController>().language;

  final result = await AiTopicService().validateTopic(
    subjectTitle: subjectTitle,
    topicTitle: attemptedTitle,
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
      return _showSuggestionsDialog(
        context: context,
        subjectTitle: subjectTitle,
        attemptedTitle: attemptedTitle,
        reason: result.reason,
        suggestions: suggestions,
      );
    }

    _showTopicMessage(
      context,
      result.reason ??
          language.pick(
            russian: 'Эта тема не относится к выбранному предмету.',
            kazakh: 'Бұл тақырып таңдалған пәнге жатпайды.',
            english: 'This topic does not belong to the selected subject.',
          ),
      isError: true,
    );
    return null;
  }

  if (result.requiresSuggestionChoice || inputChanged) {
    return _showSuggestionsDialog(
      context: context,
      subjectTitle: subjectTitle,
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
    if (trimmed.isEmpty) return;
    if (trimmed.toLowerCase() == attemptedNormalized) return;

    final duplicate = suggestions.any(
      (existing) => existing.toLowerCase() == trimmed.toLowerCase(),
    );
    if (!duplicate) {
      suggestions.add(trimmed);
    }
  }

  addSuggestion(validationResult.normalizedTitle);
  for (final suggestion in validationResult.suggestions) {
    addSuggestion(suggestion);
    if (suggestions.length == 3) break;
  }

  return suggestions;
}

Future<String?> _showSuggestionsDialog({
  required BuildContext context,
  required String subjectTitle,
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
            Text('${t['subject']}: $subjectTitle'),
            const SizedBox(height: 8),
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

// Виджет отдельной карточки темы (TopicTile). 
// Рисует белый прямоугольник, кружок статуса (галочка) и меню "Три точки"
class _TopicTile extends StatelessWidget {
  const _TopicTile({
    required this.adaptive,
    required this.topic,
    required this.isCompleted,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final AppResponsiveLayout adaptive;
  final Topic topic;
  final bool isCompleted;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final t = context.watch<SettingsController>().strings;

    return AppSurfaceCard(
      onTap: onTap,
      padding: EdgeInsets.symmetric(
        horizontal: adaptive.cardPadding,
        vertical: adaptive.compactCardPadding,
      ),
      radius: adaptive.largeRadius,
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: Row(
        children: [
          Container(
            width: adaptive.isCompact ? 26 : 28,
            height: adaptive.isCompact ? 26 : 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isCompleted
                  ? const Color(0xFF06C167)
                  : Theme.of(context).colorScheme.surfaceContainerHighest,
              border: Border.all(
                color: isCompleted
                    ? const Color(0xFF06C167)
                    : Theme.of(context).colorScheme.outline,
                width: 2,
              ),
            ),
            alignment: Alignment.center,
            child: isCompleted
                ? Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: adaptive.isCompact ? 16 : 18,
                  )
                : null,
          ),
          SizedBox(width: adaptive.compactGap),
          Expanded(
            child: Text(
              topic.title,
              maxLines: adaptive.isCompact ? 3 : 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: isCompleted
                    ? Theme.of(context).colorScheme.onSurfaceVariant
                    : Theme.of(context).colorScheme.onSurface,
                decoration: isCompleted
                    ? TextDecoration.lineThrough
                    : TextDecoration.none,
                decorationThickness: 2,
                decorationColor: const Color(0xFF98A2B3),
                height: 1.25,
              ),
            ),
          ),
          SizedBox(width: adaptive.isCompact ? 4 : 8),
          PopupMenuButton<_TopicMenuAction>(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.more_vert_rounded, color: Color(0xFF98A2B3)),
            onSelected: (value) {
              switch (value) {
                case _TopicMenuAction.edit:
                  onEdit();
                  break;
                case _TopicMenuAction.delete:
                  onDelete();
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _TopicMenuAction.edit,
                child: Text(t['edit']),
              ),
              PopupMenuItem(
                value: _TopicMenuAction.delete,
                child: Text(t['delete']),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _TopicMenuAction { edit, delete }

// Виджет, который показывается, когда тем еще нет (Пустое состояние)
class _TopicsEmptyState extends StatelessWidget {
  const _TopicsEmptyState({required this.adaptive});

  final AppResponsiveLayout adaptive;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final language = context.watch<SettingsController>().language;

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: adaptive.horizontalPadding + 12,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.menu_book_outlined,
              size: adaptive.isCompact ? 56 : 60,
              color: colorScheme.primary.withValues(alpha: 0.55),
            ),
            SizedBox(height: adaptive.compactGap + 2),
            Text(
              language.pick(
                russian: 'Пока нет тем',
                kazakh: 'Әзірге тақырыптар жоқ',
                english: 'No topics yet',
              ),
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: adaptive.compactGap - 2),
            Text(
              language.pick(
                russian:
                    'Добавь первую тему, например "Производные" или "Интегралы".',
                kazakh:
                    'Бірінші тақырыпты қосыңыз, мысалы "Туынды" немесе "Интеграл".',
                english:
                    'Add the first topic, for example "Derivatives" or "Integrals".',
              ),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.7),
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// Универсальная функция, которая рисует "шторку" снизу экрана (Bottom Sheet)
// с полем для ввода текста (используется и для создания, и для редактирования)
Future<void> _showTopicBottomSheet({
  required BuildContext context,
  required String title,
  String initialValue = '',
  required Future<bool> Function(String value) onSubmit,
}) async {
  final controller = TextEditingController(text: initialValue);
  final colorScheme = Theme.of(context).colorScheme;
  final t = context.read<SettingsController>().strings;
  final adaptive = AppResponsiveLayout.of(context);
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
              left: adaptive.horizontalPadding,
              right: adaptive.horizontalPadding,
              top: adaptive.compactGap + 4,
              bottom:
                  MediaQuery.of(sheetContext).viewInsets.bottom +
                  MediaQuery.of(sheetContext).padding.bottom +
                  adaptive.horizontalPadding,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  margin: EdgeInsets.only(bottom: adaptive.compactGap + 4),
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
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                SizedBox(height: adaptive.compactGap),
                TextField(
                  controller: controller,
                  autofocus: true,
                  enabled: !isSubmitting,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => submit(),
                  decoration: InputDecoration(
                    labelText: t['topicName'],
                    hintText: t['topicNameHint'],
                  ),
                ),
                SizedBox(height: adaptive.compactGap + 4),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: isSubmitting ? null : submit,
                    child: Text(isSubmitting ? t['checking'] : t['save']),
                  ),
                ),
                SizedBox(height: adaptive.compactGap - 2),
              ],
            ),
          );
        },
      );
    },
  );
}

// Показывает диалоговое окно для подтверждения удаления темы
Future<void> _confirmDeleteTopic(BuildContext context, Topic topic) async {
  final language = context.read<SettingsController>().language;
  final t = context.read<SettingsController>().strings;

  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text(
          language.pick(
            russian: 'Удалить тему?',
            kazakh: 'Тақырыпты жою керек пе?',
            english: 'Delete topic?',
          ),
        ),
        content: Text(
          language.pick(
            russian:
                'Сейчас удалим "${topic.title}". Позже с этой темой будут связаны тесты и результаты.',
            kazakh:
                'Қазір "${topic.title}" жойылады. Кейін бұл тақырыппен тесттер мен нәтижелер байланысады.',
            english:
                '"${topic.title}" will be deleted now. Later this topic will be linked to quizzes and results.',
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
    await context.read<TopicsController>().deleteTopic(topic.subjectId, topic.id);
  }
}

// Показывает маленькое уведомление (SnackBar) снизу экрана (например: "Тема добавлена" или ошибка)
void _showTopicMessage(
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
