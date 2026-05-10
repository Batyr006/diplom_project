import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../controllers/reminders/reminders_controller.dart';
import '../../../controllers/results/results_controller.dart';
import '../../../controllers/settings/settings_controller.dart';
import '../../../controllers/topics/topic_quiz_controller.dart';
import '../../../models/app_language.dart';
import '../../../models/quiz_difficulty.dart';
import '../../../models/quiz_mistake.dart';
import '../../../models/topic.dart';
import '../../../routes/routes.dart';
import '../../../services/ai/ai_quiz_review_service.dart';
import '../../../services/quiz/quiz_attempt_service.dart';
import '../../theme/app_responsive.dart';
import '../../widgets/common/app_layout.dart';
import '../../widgets/common/app_primitives.dart';
import '../../widgets/dashboard/dashboard_widgets.dart';

// Экран тестирования (Quiz). Позволяет пользователю пройти тест по теме и показывает результаты.
class TopicQuizScreen extends StatefulWidget {
  const TopicQuizScreen({
    super.key,
    required this.topic,
    required this.subjectTitle,
    required this.subjectId,
    this.initialDifficulty = QuizDifficulty.normal,
    this.controller,
    this.quizAttemptService,
    this.quizReviewService,
    this.autoStartQuiz = true,
    this.enablePostQuizActions = true,
  });

  final Topic topic;
  final String subjectTitle;
  final String subjectId;
  final QuizDifficulty initialDifficulty;
  final TopicQuizController? controller;
  final QuizAttemptService? quizAttemptService;
  final AiQuizReviewService? quizReviewService;
  final bool autoStartQuiz;
  final bool enablePostQuizActions;

  @override
  State<TopicQuizScreen> createState() => _TopicQuizScreenState();
}

class _TopicQuizScreenState extends State<TopicQuizScreen> {
  late final TopicQuizController _controller;
  late final bool _ownsController;
  late final QuizAttemptService _quizAttemptService;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TopicQuizController();
    _ownsController = widget.controller == null;
    _quizAttemptService = widget.quizAttemptService ?? QuizAttemptService();
    if (widget.autoStartQuiz) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final language = context.read<SettingsController>().language;
        _controller.startQuiz(
          subjectTitle: widget.subjectTitle,
          topicTitle: widget.topic.title,
          difficulty: widget.initialDifficulty,
          language: language,
        );
      });
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  // Обрабатывает завершение теста. Сохраняет результаты на сервере и создает напоминание (если нужно).
  Future<void> _handleQuizFinished(TopicQuizController controller) async {
    controller.markPostQuizHandled();
    final settings = context.read<SettingsController>();
    final t = settings.strings;
    final language = settings.language;

    try {
      await _quizAttemptService.saveAttempt(
        subjectId: widget.subjectId,
        topicId: widget.topic.id,
        difficulty: controller.difficulty,
        questions: controller.questions,
        selectedAnswers: controller.selectedAnswers,
        correctAnswers: controller.correctAnswers,
      );
      if (!mounted) return;
      await context.read<ResultsController>().loadResults();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t['quizSaveError']),
            backgroundColor: Colors.red,
          ),
        );
      }
    }

    if (!mounted) return;

    final reminder = await context
        .read<RemindersController>()
        .createAutoReminder(
          subjectId: widget.subjectId,
          subjectTitle: widget.subjectTitle,
          topicId: widget.topic.id,
          topicTitle: widget.topic.title,
          percent: controller.percent,
        );

    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          reminder.attemptsRemaining > 0
              ? language.pick(
                  russian:
                      'Напоминание создано. Осталось попыток: ${reminder.attemptsRemaining} из ${reminder.maxAttempts}.',
                  kazakh:
                      'Еске салу құрылды. Қалған мүмкіндік: ${reminder.attemptsRemaining} / ${reminder.maxAttempts}.',
                  english:
                      'Reminder created. Attempts left: ${reminder.attemptsRemaining} of ${reminder.maxAttempts}.',
                )
              : language.pick(
                  russian:
                      'Напоминание создано. Лимит попыток по этой теме исчерпан.',
                  kazakh:
                      'Еске салу құрылды. Бұл тақырып бойынша мүмкіндік шегіне жетті.',
                  english:
                      'Reminder created. The attempt limit for this topic has been reached.',
                ),
        ),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 88),
        backgroundColor: Colors.green,
        action: SnackBarAction(
          label: t['remindersAction'],
          textColor: Colors.white,
          onPressed: () => context.go(Routes.reminders),
        ),
      ),
    );
  }

  void _showMistakesSheet(List<QuizMistake> mistakes) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return FractionallySizedBox(
          heightFactor: 0.88,
          child: _QuizMistakesSheet(
            mistakes: mistakes,
            subjectTitle: widget.subjectTitle,
            topicTitle: widget.topic.title,
            reviewService: widget.quizReviewService,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final language = settings.language;

    return ChangeNotifierProvider<TopicQuizController>.value(
      value: _controller,
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final adaptive = AppResponsiveLayout.of(
              context,
              width: constraints.maxWidth,
            );

            return Consumer<TopicQuizController>(
              builder: (context, controller, _) {
                if (widget.enablePostQuizActions &&
                    controller.needsPostQuizActions) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      _handleQuizFinished(controller);
                    }
                  });
                }

                final isFinished = controller.isFinished;

                return Column(
                  children: [
                    _QuizHeader(
                      adaptive: adaptive,
                      controller: controller,
                      subjectTitle: widget.subjectTitle,
                      topicTitle: widget.topic.title,
                      language: language,
                      onBack: () => Navigator.of(context).pop(),
                      onRestart: () => controller.restartQuiz(
                        subjectTitle: widget.subjectTitle,
                        topicTitle: widget.topic.title,
                        language: language,
                      ),
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: () => controller.restartQuiz(
                          subjectTitle: widget.subjectTitle,
                          topicTitle: widget.topic.title,
                          language: language,
                        ),
                        child: CustomScrollView(
                          physics: const BouncingScrollPhysics(),
                          slivers: [
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  adaptive.horizontalPadding,
                                  isFinished ? 24 : 16,
                                  adaptive.horizontalPadding,
                                  32,
                                ),
                                child: _QuizContent(
                                  adaptive: adaptive,
                                  controller: controller,
                                  subjectTitle: widget.subjectTitle,
                                  topicTitle: widget.topic.title,
                                  onShowMistakes: _showMistakesSheet,
                                  language: language,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

// Верхняя шапка теста (Header). Показывает прогресс-бар или итоговый балл, если тест завершен.
class _QuizHeader extends StatelessWidget {
  const _QuizHeader({
    required this.adaptive,
    required this.controller,
    required this.subjectTitle,
    required this.topicTitle,
    required this.language,
    required this.onBack,
    required this.onRestart,
  });

  final AppResponsiveLayout adaptive;
  final TopicQuizController controller;
  final String subjectTitle;
  final String topicTitle;
  final AppLanguage language;
  final VoidCallback onBack;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final t = context.watch<SettingsController>().strings;
    final isFinished = controller.isFinished;
    final isLoading = controller.isLoading;

    final Color headerColor1;
    final Color headerColor2;
    final Widget content;

    if (isLoading) {
      headerColor1 = const Color(0xFF2E75FF);
      headerColor2 = const Color(0xFF1B62F3);
      content = const SizedBox.shrink();
    } else if (isFinished) {
      headerColor1 = const Color(0xFFFF9D00);
      headerColor2 = const Color(0xFFFF7A00);
      content = Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.emoji_events_rounded,
              color: Colors.white,
              size: 54,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${controller.percent}%',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 48,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            controller.percent >= 80
                ? language.pick(
                    russian: 'Отлично! 🔥',
                    kazakh: 'Керемет! 🔥',
                    english: 'Excellent! рџ”Ґ',
                  )
                : controller.percent >= 50
                ? language.pick(
                    russian: 'Хорошо! 👍',
                    kazakh: 'Жақсы! 👍',
                    english: 'Good! рџ‘Ќ',
                  )
                : language.pick(
                    russian: 'Нужно повторить 📚',
                    kazakh: 'Қайталау керек 📚',
                    english: 'Need review рџ“љ',
                  ),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );
    } else {
      headerColor1 = const Color(0xFF00D177);
      headerColor2 = const Color(0xFF00B26B);
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                '${t['question']} ${controller.currentIndex + 1} из ${controller.totalQuestions}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              ),
              const SizedBox(width: 12),
              Text(
                '${(controller.progress * 100).toInt()}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: controller.progress,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ],
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [headerColor1, headerColor2],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            adaptive.horizontalPadding,
            12,
            adaptive.horizontalPadding,
            isFinished ? 40 : 28,
          ),
          child: DashboardWidthClamp(
            child: Column(
              crossAxisAlignment: isFinished
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AppHeaderActionButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: onBack,
                    ),
                    const Spacer(),
                    if (!isFinished)
                      AppHeaderActionButton(
                        icon: Icons.refresh_rounded,
                        onTap: isLoading ? () {} : onRestart,
                      ),
                  ],
                ),
                SizedBox(height: isFinished ? 24 : 18),
                content,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Основной контент теста. Переключается между состояниями загрузки, ошибки, вопроса и результатов.
class _QuizContent extends StatelessWidget {
  const _QuizContent({
    required this.adaptive,
    required this.controller,
    required this.subjectTitle,
    required this.topicTitle,
    required this.onShowMistakes,
    required this.language,
  });

  final AppResponsiveLayout adaptive;
  final TopicQuizController controller;
  final String subjectTitle;
  final String topicTitle;
  final ValueChanged<List<QuizMistake>> onShowMistakes;
  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoading) {
      return _LoadingCard(adaptive: adaptive);
    }

    if (controller.error != null) {
      return _ErrorCard(adaptive: adaptive, error: controller.error!);
    }

    if (controller.isFinished) {
      return _ResultCardResponsive(
        adaptive: adaptive,
        correctAnswers: controller.correctAnswers,
        totalQuestions: controller.totalQuestions,
        percent: controller.percent,
        mistakes: controller.mistakes,
        onShowMistakes: () => onShowMistakes(controller.mistakes),
        onRestart: () {
          controller.restartQuiz(
            subjectTitle: subjectTitle,
            topicTitle: topicTitle,
            language: language,
          );
        },
        language: language,
      );
    }

    final question = controller.currentQuestion;
    final hasValidQuestion =
        question != null &&
        question.text.trim().isNotEmpty &&
        question.options.isNotEmpty &&
        question.options.every((option) => option.trim().isNotEmpty);
    if (!hasValidQuestion) {
      return _ErrorCard(
        adaptive: adaptive,
        error: context.read<SettingsController>().strings['questionNotFound'],
      );
    }

    return _QuestionCard(
      adaptive: adaptive,
      questionText: question.text,
      options: question.options,
      selectedIndex: controller.selectedIndex,
      currentNumber: controller.currentIndex + 1,
      totalQuestions: controller.totalQuestions,
      progress: controller.progress,
      onSelect: controller.selectAnswer,
      onNext: controller.nextQuestion,
    );
  }
}

// Карточка с вопросом теста. Показывает текст вопроса и варианты ответов.
class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.adaptive,
    required this.questionText,
    required this.options,
    required this.selectedIndex,
    required this.currentNumber,
    required this.totalQuestions,
    required this.progress,
    required this.onSelect,
    required this.onNext,
  });

  final AppResponsiveLayout adaptive;
  final String questionText;
  final List<String> options;
  final int? selectedIndex;
  final int currentNumber;
  final int totalQuestions;
  final double progress;
  final ValueChanged<int> onSelect;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final t = context.watch<SettingsController>().strings;

    return DashboardWidthClamp(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t['quizByTopicTitle'],
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            questionText,
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
          ),
          SizedBox(height: adaptive.sectionGap + 4),
          ...List.generate(options.length, (index) {
            final selected = selectedIndex == index;

            return Padding(
              padding: EdgeInsets.only(bottom: adaptive.compactGap),
              child: InkWell(
                borderRadius: BorderRadius.circular(adaptive.mediumRadius),
                onTap: () => onSelect(index),
                child: Container(
                  padding: EdgeInsets.all(adaptive.compactCardPadding),
                  decoration: BoxDecoration(
                    color: selected
                        ? colorScheme.primary.withValues(alpha: 0.12)
                        : colorScheme.surface.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(adaptive.mediumRadius),
                    border: Border.all(
                      color: selected
                          ? colorScheme.primary
                          : colorScheme.outline.withValues(alpha: 0.10),
                      width: selected ? 1.4 : 1,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(
                          selected
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          color: selected
                              ? colorScheme.primary
                              : colorScheme.onSurface.withValues(alpha: 0.48),
                        ),
                      ),
                      SizedBox(width: adaptive.compactGap),
                      Expanded(
                        child: Text(
                          options[index],
                          style: textTheme.bodyLarge?.copyWith(
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          SizedBox(height: adaptive.compactGap - 4),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: selectedIndex == null ? null : onNext,
              child: Text(
                currentNumber == totalQuestions
                    ? t['finish']
                    : t['nextQuestion'],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Карточка с результатами пройденного теста. Показывает статистику и кнопку просмотра ошибок.
class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.adaptive,
    required this.correctAnswers,
    required this.totalQuestions,
    required this.percent,
    required this.mistakes,
    required this.onRestart,
    required this.onShowMistakes,
    required this.language,
  });

  final AppResponsiveLayout adaptive;
  final int correctAnswers;
  final int totalQuestions;
  final int percent;
  final List<QuizMistake> mistakes;
  final VoidCallback onRestart;
  final VoidCallback onShowMistakes;
  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final t = context.watch<SettingsController>().strings;
    final strongResult = percent >= RemindersController.strongResultThreshold;

    return DashboardWidthClamp(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: AppSurfaceCard(
            padding: const EdgeInsets.all(24),
            radius: adaptive.largeRadius,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t['quizResultTitle'],
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  alignment: WrapAlignment.spaceAround,
                  children: [
                    _StatItem(
                      label: language.pick(
                        russian: 'Правильно',
                        kazakh: 'Р”Т±СЂС‹СЃ',
                        english: 'Correct',
                      ),
                      value: '$correctAnswers',
                      color: const Color(0xFF00D177),
                    ),
                    _StatItem(
                      label: language.pick(
                        russian: 'Ошибок',
                        kazakh: 'ТљР°С‚Рµ',
                        english: 'Mistakes',
                      ),
                      value: '${mistakes.length}',
                      color: const Color(0xFFFF4B26),
                    ),
                    _StatItem(
                      label: language.pick(
                        russian: 'Всего',
                        kazakh: 'Р‘Р°СЂР»С‹Т“С‹',
                        english: 'Total',
                      ),
                      value: '$totalQuestions',
                      color: const Color(0xFF4C66FF),
                    ),
                  ],
                ),
              ],
            ),
            ),
          ),
          const SizedBox(height: 20),
          if (mistakes.isNotEmpty)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onShowMistakes,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFF6A2A),
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                icon: const Icon(
                  Icons.error_outline_rounded,
                  size: 20,
                ),
                label: Text(t['myMistakes']),
              ),
            ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(adaptive.largeRadius),
              border: Border.all(color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.1)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_rounded,
                  color: Color(0xFF4C66FF),
                  size: 24,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        language.pick(
                          russian: 'Напоминание создано',
                          kazakh: 'Р•СЃРєРµ СЃР°Р»Сѓ Т›Т±СЂС‹Р»РґС‹',
                          english: 'Reminder created',
                        ),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        strongResult
                            ? language.pick(
                                russian:
                                    'Мы напомним вам повторить эту тему через 5 дней',
                                kazakh:
                                    'Біз бұл тақырыпты 5 күннен кейін қайталауды ескертеміз',
                                english:
                                    'We will remind you to review this topic in 5 days',
                              )
                            : language.pick(
                                russian:
                                    'Мы напомним вам повторить эту тему завтра',
                                kazakh:
                                    'Біз бұл тақырыпты ертең қайталауды ескертеміз',
                                english:
                                    'We will remind you to review this topic tomorrow',
                              ),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 13,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: AppGradientButton(
              onPressed: () => Navigator.of(context).pop(),
              label: language.pick(
                russian: 'Вернуться к теме',
                kazakh: 'РўР°Т›С‹СЂС‹РїТ›Р° РѕСЂР°Р»Сѓ',
                english: 'Back to topic',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ResultCardResponsive extends StatelessWidget {
  const _ResultCardResponsive({
    required this.adaptive,
    required this.correctAnswers,
    required this.totalQuestions,
    required this.percent,
    required this.mistakes,
    required this.onRestart,
    required this.onShowMistakes,
    required this.language,
  });

  final AppResponsiveLayout adaptive;
  final int correctAnswers;
  final int totalQuestions;
  final int percent;
  final List<QuizMistake> mistakes;
  final VoidCallback onRestart;
  final VoidCallback onShowMistakes;
  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final t = context.watch<SettingsController>().strings;
    final strongResult = percent >= RemindersController.strongResultThreshold;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reminderBackground = isDark ? const Color(0xFF232132) : const Color(0xFFF1ECFF);

    return DashboardWidthClamp(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: AppSurfaceCard(
                padding: const EdgeInsets.all(24),
                radius: adaptive.largeRadius,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t['quizResultTitle'],
                      style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _StatItem(
                            label: language.pick(
                              russian: 'Правильно',
                              kazakh: 'Дұрыс',
                              english: 'Correct',
                            ),
                            value: '$correctAnswers',
                            color: const Color(0xFF00D177),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatItem(
                            label: language.pick(
                              russian: 'Ошибок',
                              kazakh: 'Қате',
                              english: 'Mistakes',
                            ),
                            value: '${mistakes.length}',
                            color: const Color(0xFFFF4B26),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatItem(
                            label: language.pick(
                              russian: 'Всего',
                              kazakh: 'Барлығы',
                              english: 'Total',
                            ),
                            value: '$totalQuestions',
                            color: const Color(0xFF4C66FF),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (mistakes.isNotEmpty)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onShowMistakes,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFF6A2A),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.error_outline_rounded, size: 20),
                  label: Text(t['myMistakes']),
                ),
              ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: reminderBackground,
                borderRadius: BorderRadius.circular(adaptive.largeRadius),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.12),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    color: Color(0xFF4C66FF),
                    size: 24,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          language.pick(
                            russian: 'Напоминание создано',
                            kazakh: 'Еске салу құрылды',
                            english: 'Reminder created',
                          ),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          strongResult
                              ? language.pick(
                                  russian:
                                      'Мы пришлём пуш-напоминание на телефон через 5 дней, чтобы вы вернулись к теме.',
                                  kazakh:
                                      'Біз телефонға push-ескерту жібереміз: 5 күннен кейін осы тақырыпқа қайта ораласыз.',
                                  english:
                                      'We will send a push reminder to your phone in 5 days so you can get back to this topic.',
                                )
                              : language.pick(
                                  russian:
                                      'Мы пришлём пуш-напоминание на телефон завтра в сохранённое время.',
                                  kazakh:
                                      'Біз телефонға push-ескерту жібереміз: ертең сақталған уақытта.',
                                  english:
                                      'We will send a push reminder to your phone tomorrow at the saved time.',
                                ),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: AppGradientButton(
                onPressed: () => Navigator.of(context).pop(),
                label: language.pick(
                  russian: 'Вернуться к теме',
                  kazakh: 'Тақырыпқа оралу',
                  english: 'Back to topic',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuizMistakesSheet extends StatefulWidget {
  const _QuizMistakesSheet({
    required this.mistakes,
    required this.subjectTitle,
    required this.topicTitle,
    this.reviewService,
  });

  final List<QuizMistake> mistakes;
  final String subjectTitle;
  final String topicTitle;
  final AiQuizReviewService? reviewService;

  @override
  State<_QuizMistakesSheet> createState() => _QuizMistakesSheetState();
}

class _QuizMistakesSheetState extends State<_QuizMistakesSheet> {
  late final AiQuizReviewService _service;
  final Map<String, String> _answers = {};
  final Set<String> _loadingIds = <String>{};

  @override
  void initState() {
    super.initState();
    _service = widget.reviewService ?? AiQuizReviewService();
  }

  Future<void> _loadExplanation(QuizMistake mistake) async {
    if (_loadingIds.contains(mistake.id) || _answers.containsKey(mistake.id)) {
      return;
    }

    final language = context.read<SettingsController>().language;
    final t = context.read<SettingsController>().strings;

    setState(() {
      _loadingIds.add(mistake.id);
    });

    try {
      final response = await _service.explainMistake(
        subjectTitle: widget.subjectTitle,
        topicTitle: widget.topicTitle,
        questionText: mistake.question.text,
        userAnswer: mistake.selectedAnswer,
        correctAnswer: mistake.correctAnswer,
        language: language,
      );

      if (!mounted) return;
      setState(() {
        _answers[mistake.id] = response;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _answers[mistake.id] = t['mistakeExplanationError'];
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingIds.remove(mistake.id);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<SettingsController>().strings;
    final adaptive = AppResponsiveLayout.of(context);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(
              adaptive.horizontalPadding,
              12,
              adaptive.horizontalPadding,
              20,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFFF7A00), Color(0xFFFF4B26)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        t['mistakesTitle'],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    AppHeaderActionButton(
                      icon: Icons.close_rounded,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.fromLTRB(
                adaptive.horizontalPadding,
                adaptive.compactGap - 2,
                adaptive.horizontalPadding,
                adaptive.horizontalPadding,
              ),
              itemCount: widget.mistakes.length,
              itemBuilder: (context, index) {
                final mistake = widget.mistakes[index];
                final explanation = _answers[mistake.id];
                final isLoading = _loadingIds.contains(mistake.id);

                return Padding(
                  padding: EdgeInsets.only(bottom: adaptive.compactGap),
                  child: AppSurfaceCard(
                    padding: EdgeInsets.all(adaptive.compactCardPadding),
                    radius: adaptive.mediumRadius,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${t['question']} ${mistake.questionNumber}',
                          style: TextStyle(
                            color: const Color(0xFFFF4B26),
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          mistake.question.text,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            height: 1.35,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _MistakeAnswerRow(
                          label: t['yourAnswer'],
                          value: mistake.selectedAnswer,
                          isCorrect: false,
                        ),
                        const SizedBox(height: 8),
                        _MistakeAnswerRow(
                          label: t['correctAnswer'],
                          value: mistake.correctAnswer,
                          isCorrect: true,
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: isLoading
                                ? null
                                : () => _loadExplanation(mistake),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              side: BorderSide(color: Theme.of(context).colorScheme.outline),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              isLoading ? t['explaining'] : t['explainMistake'],
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                        if (explanation != null) ...[
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.1),
                              ),
                            ),
                            child: Text(
                              explanation,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                fontSize: 14,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({required this.adaptive});

  final AppResponsiveLayout adaptive;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        vertical: adaptive.sectionGap * 2 + 6,
        horizontal: adaptive.cardPadding,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.74),
        borderRadius: BorderRadius.circular(adaptive.largeRadius),
      ),
      child: const Center(child: CircularProgressIndicator()),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.adaptive, required this.error});

  final AppResponsiveLayout adaptive;
  final String error;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(adaptive.cardPadding),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.74),
        borderRadius: BorderRadius.circular(adaptive.largeRadius),
      ),
      child: Text(
        error,
        style: textTheme.bodyLarge?.copyWith(
          color: colorScheme.error,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MistakeAnswerRow extends StatelessWidget {
  const _MistakeAnswerRow({
    required this.label,
    required this.value,
    required this.isCorrect,
  });

  final String label;
  final String value;
  final bool isCorrect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isCorrect
                ? const Color(0xFF00D177)
                : Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}
