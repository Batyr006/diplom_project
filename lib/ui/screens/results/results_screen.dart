import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../controllers/results/results_controller.dart';
import '../../../controllers/settings/settings_controller.dart';
import '../../../models/app_language.dart';
import '../../../models/quiz_attempt_record.dart';

import '../../theme/app_theme.dart';

import '../../widgets/common/app_primitives.dart';
import '../../widgets/dashboard/dashboard_widgets.dart';

enum _ResultPresetFilter { newest, today, week, month }

// Экран результатов. Показывает график успеваемости, средний балл и историю тестов.
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  _ResultPresetFilter _preset = _ResultPresetFilter.newest;

  // Главная функция отрисовки экрана результатов
  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ResultsController>();
    final settings = context.watch<SettingsController>();
    final language = settings.language;
    final attempts = _applyFilters(controller.attempts);
    final summary = _SummaryData.from(attempts, language);

    return Scaffold(
      body: controller.isLoading
          ? const Center(child: CircularProgressIndicator())
          : controller.error != null
              ? Center(child: Text(controller.error!))
              : RefreshIndicator(
                  onRefresh: () => context.read<ResultsController>().loadResults(),
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      // ── Header ──
                      _HeaderWithStats(summary: summary, language: language),
                      const SizedBox(height: 36),
                      // ── Filters ──
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                        child: DashboardWidthClamp(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: _ResultPresetFilter.values.map((f) {
                                return DashboardFilterPill(
                                  label: _filterLabel(language, f),
                                  selected: _preset == f,
                                  onTap: () => setState(() => _preset = f),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
                      if (attempts.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(32),
                          child: _EmptyCard(message: _emptyText(language)),
                        )
                      else ...[
                        // ── Bar chart ──
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                          child: DashboardWidthClamp(
                            child: _SubjectBarChart(attempts: attempts, language: language),
                          ),
                        ),
                        // ── Strong topics ──
                        if (summary.strongTopics.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                            child: DashboardWidthClamp(
                              child: _TopicListCard(
                                icon: Icons.emoji_events_rounded,
                                iconColor: const Color(0xFF12B76A),
                                title: language.pick(
                                  russian: 'Сильные темы',
                                  kazakh: 'Күшті тақырыптар',
                                  english: 'Strong topics',
                                ),
                                topics: summary.strongTopics,
                                barColor: const Color(0xFF12B76A),
                              ),
                            ),
                          ),
                        // ── Weak topics ──
                        if (summary.weakTopics.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                            child: DashboardWidthClamp(
                              child: _TopicListCard(
                                icon: Icons.gps_fixed_rounded,
                                iconColor: const Color(0xFFF04438),
                                title: language.pick(
                                  russian: 'Требуют внимания',
                                  kazakh: 'Назар аударуды қажет етеді',
                                  english: 'Need attention',
                                ),
                                topics: summary.weakTopics,
                                barColor: const Color(0xFFF04438),
                              ),
                            ),
                          ),
                        // ── Detailed analytics button ──
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                          child: DashboardWidthClamp(
                            child: AppGradientButton(
                              label: language.pick(
                                russian: 'Подробная аналитика',
                                kazakh: 'Толық аналитика',
                                english: 'Detailed analytics',
                              ),
                              leading: const Icon(Icons.bar_chart_rounded, color: Colors.white, size: 20),
                              onPressed: () => context.push('/results/analytics'),
                            ),
                          ),
                        ),
                        // ── Quiz history ──
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 28, 16, 0),
                          child: DashboardWidthClamp(
                            child: _SectionHeader(
                              title: language.pick(
                                russian: 'История тестов',
                                kazakh: 'Тест тарихы',
                                english: 'Quiz history',
                              ),
                            ),
                          ),
                        ),
                        ...attempts.take(10).map((a) => Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                              child: DashboardWidthClamp(
                                child: _QuizHistoryCard(attempt: a, language: language),
                              ),
                            )),
                        const SizedBox(height: 32),
                      ],
                    ],
                  ),
                ),
    );
  }

  String _filterLabel(AppLanguage lang, _ResultPresetFilter f) {
    switch (f) {
      case _ResultPresetFilter.newest:
        return lang.pick(russian: 'Новые', kazakh: 'Жаңа', english: 'New');
      case _ResultPresetFilter.today:
        return lang.pick(russian: 'Сегодня', kazakh: 'Бүгін', english: 'Today');
      case _ResultPresetFilter.week:
        return lang.pick(russian: 'Неделя', kazakh: 'Апта', english: 'Week');
      case _ResultPresetFilter.month:
        return lang.pick(russian: 'Месяц', kazakh: 'Ай', english: 'Month');
    }
  }

  String _emptyText(AppLanguage lang) {
    return lang.pick(
      russian: 'Результаты появятся после прохождения тестов.',
      kazakh: 'Нәтижелер тест тапсырғаннан кейін пайда болады.',
      english: 'Results will appear after quiz attempts.',
    );
  }

  // Фильтрует результаты по времени (Новые, Сегодня, Неделя, Месяц)
  List<QuizAttemptRecord> _applyFilters(List<QuizAttemptRecord> items) {
    final now = DateTime.now();
    var filtered = items.where((item) {
      switch (_preset) {
        case _ResultPresetFilter.newest:
          return true;
        case _ResultPresetFilter.today:
          return item.createdAt.year == now.year &&
              item.createdAt.month == now.month &&
              item.createdAt.day == now.day;
        case _ResultPresetFilter.week:
          return item.createdAt.isAfter(now.subtract(const Duration(days: 7)));
        case _ResultPresetFilter.month:
          return item.createdAt.year == now.year &&
              item.createdAt.month == now.month;
      }
    }).toList();
    if (_preset == _ResultPresetFilter.newest && filtered.length > 12) {
      filtered = filtered.take(12).toList();
    }
    return filtered;
  }
}

// ─────────────────────────────────────────────
// Header with overlapping stat cards
// ─────────────────────────────────────────────
// Верхняя шапка экрана с градиентом и карточками (Средний балл, Лучший балл)
class _HeaderWithStats extends StatelessWidget {
  final _SummaryData summary;
  final AppLanguage language;
  const _HeaderWithStats({required this.summary, required this.language});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 16, bottom: 56),
          decoration: const BoxDecoration(gradient: AppTheme.brandGradient),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  language.pick(russian: 'Результаты', kazakh: 'Нәтижелер', english: 'Results'),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  language.pick(
                    russian: 'Отслеживайте свой прогресс',
                    kazakh: 'Прогрессіңізді қадағалаңыз',
                    english: 'Track your progress',
                  ),
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: -28,
          child: Row(
            children: [
              Expanded(
                child: _OverlapStatCard(
                  icon: Icons.trending_up_rounded,
                  iconColor: const Color(0xFF3538CD),
                  label: language.pick(russian: 'Средний балл', kazakh: 'Орташа балл', english: 'Average'),
                  value: '${summary.averagePercent}%',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _OverlapStatCard(
                  icon: Icons.stars_rounded,
                  iconColor: const Color(0xFFF79009),
                  label: language.pick(russian: 'Лучший балл', kazakh: 'Ең жақсы', english: 'Best'),
                  value: '${summary.bestPercent}%',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Карточка статистики, которая наполовину "наползает" на градиентную шапку
class _OverlapStatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  const _OverlapStatCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x120E1A33), blurRadius: 18, offset: Offset(0, 8))],
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF667085), fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: iconColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Bar chart section
// ─────────────────────────────────────────────
// График (Bar Chart), показывающий успеваемость по предметам в виде столбцов
class _SubjectBarChart extends StatelessWidget {
  final List<QuizAttemptRecord> attempts;
  final AppLanguage language;
  const _SubjectBarChart({required this.attempts, required this.language});

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<int>>{};
    for (final a in attempts) {
      final key = a.subjectTitle.isEmpty ? '?' : a.subjectTitle;
      groups.putIfAbsent(key, () => []).add(a.percent);
    }
    final items = groups.entries.map((e) {
      final avg = e.value.reduce((a, b) => a + b) / math.max(1, e.value.length);
      return MapEntry(e.key, avg.round());
    }).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (items.isEmpty) return const SizedBox.shrink();

    final barColors = [
      const Color(0xFF12B76A),
      const Color(0xFF6C63FF),
      const Color(0xFFF79009),
      const Color(0xFFF04438),
      const Color(0xFF3538CD),
      const Color(0xFFB04CFF),
    ];

    return AppSurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            language.pick(russian: 'Прогресс по предметам', kazakh: 'Пәндер бойынша прогресс', english: 'Subject progress'),
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Y-axis labels
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [100, 75, 50, 25, 0]
                      .map((v) => Text('$v', style: const TextStyle(fontSize: 11, color: Color(0xFF667085))))
                      .toList(),
                ),
                const SizedBox(width: 8),
                // Bars
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: items.take(5).toList().asMap().entries.map((entry) {
                      final i = entry.key;
                      final item = entry.value;
                      final color = barColors[i % barColors.length];
                      final heightFraction = item.value / 100.0;
                      // Shorten label
                      String shortLabel = item.key;
                      if (shortLabel.length > 6) shortLabel = '${shortLabel.substring(0, 5)}…';
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                height: 150 * heightFraction,
                                decoration: BoxDecoration(
                                  color: color,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(shortLabel, style: const TextStyle(fontSize: 10, color: Color(0xFF667085)), overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Strong/Weak topics list card
// ─────────────────────────────────────────────
// Карточка со списком "Сильных" или "Слабых" тем
class _TopicListCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final List<_TopicStat> topics;
  final Color barColor;
  const _TopicListCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.topics,
    required this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 22),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
            ],
          ),
          const SizedBox(height: 16),
          ...topics.take(4).map((t) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                              if (t.subject.isNotEmpty)
                                Text(t.subject, style: const TextStyle(fontSize: 12, color: Color(0xFF667085))),
                            ],
                          ),
                        ),
                        Text('${t.percent}%', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: barColor)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    AppProgressBar(value: t.percent / 100, color: barColor, height: 6, backgroundColor: const Color(0xFFF2F4F7)),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Quiz history card with round score badge
// ─────────────────────────────────────────────
// Карточка с история одного пройденного теста (круглый бейдж с баллом и дата)
class _QuizHistoryCard extends StatelessWidget {
  final QuizAttemptRecord attempt;
  final AppLanguage language;
  const _QuizHistoryCard({required this.attempt, required this.language});

  Color _scoreColor(int p) {
    if (p >= 75) return const Color(0xFF12B76A);
    if (p >= 50) return const Color(0xFFF79009);
    return const Color(0xFFF04438);
  }

  @override
  Widget build(BuildContext context) {
    final sc = _scoreColor(attempt.percent);
    final localizations = MaterialLocalizations.of(context);
    final dateStr = localizations.formatShortDate(attempt.createdAt);

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: sc, shape: BoxShape.circle),
            child: Center(
              child: Text(
                '${attempt.percent}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  attempt.topicTitle.isEmpty ? '—' : attempt.topicTitle,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  attempt.subjectTitle.isEmpty ? '—' : attempt.subjectTitle,
                  style: const TextStyle(fontSize: 13, color: Color(0xFF667085)),
                ),
              ],
            ),
          ),
          Text(dateStr, style: const TextStyle(fontSize: 12, color: Color(0xFF667085))),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Section header
// ─────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 19));
  }
}

// ─────────────────────────────────────────────
// Empty card
// ─────────────────────────────────────────────
class _EmptyCard extends StatelessWidget {
  final String message;
  const _EmptyCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
    );
  }
}

// ─────────────────────────────────────────────
// Summary data model
// ─────────────────────────────────────────────
class _TopicStat {
  final String name;
  final String subject;
  final int percent;
  const _TopicStat({required this.name, required this.subject, required this.percent});
}

class _SummaryData {
  final int averagePercent;
  final int bestPercent;
  final List<_TopicStat> strongTopics;
  final List<_TopicStat> weakTopics;

  const _SummaryData({
    required this.averagePercent,
    required this.bestPercent,
    required this.strongTopics,
    required this.weakTopics,
  });

  factory _SummaryData.from(List<QuizAttemptRecord> attempts, AppLanguage lang) {
    if (attempts.isEmpty) {
      return const _SummaryData(averagePercent: 0, bestPercent: 0, strongTopics: [], weakTopics: []);
    }
    final total = attempts.fold<int>(0, (s, a) => s + a.percent);
    final best = attempts.map((a) => a.percent).reduce((a, b) => a > b ? a : b);

    final topicGroups = <String, _TopicAgg>{};
    for (final a in attempts) {
      final key = a.topicTitle.isEmpty ? '?' : a.topicTitle;
      topicGroups.putIfAbsent(key, () => _TopicAgg(a.subjectTitle)).add(a.percent);
    }

    final strong = <_TopicStat>[];
    final weak = <_TopicStat>[];
    for (final e in topicGroups.entries) {
      final avg = e.value.average;
      final stat = _TopicStat(name: e.key, subject: e.value.subject, percent: avg);
      if (avg >= 75) {
        strong.add(stat);
      } else if (avg < 60) {
        weak.add(stat);
      }
    }
    strong.sort((a, b) => b.percent.compareTo(a.percent));
    weak.sort((a, b) => a.percent.compareTo(b.percent));

    return _SummaryData(
      averagePercent: (total / attempts.length).round(),
      bestPercent: best,
      strongTopics: strong,
      weakTopics: weak,
    );
  }
}

class _TopicAgg {
  final String subject;
  final List<int> _scores = [];
  _TopicAgg(this.subject);
  void add(int score) => _scores.add(score);
  int get average => (_scores.reduce((a, b) => a + b) / math.max(1, _scores.length)).round();
}
