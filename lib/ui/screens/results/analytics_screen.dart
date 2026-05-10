import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/results/results_controller.dart';
import '../../../controllers/settings/settings_controller.dart';
import '../../../models/app_language.dart';
import '../../../models/quiz_attempt_record.dart';
import '../../theme/app_theme.dart';

import '../../widgets/common/app_primitives.dart';
import '../../widgets/dashboard/dashboard_widgets.dart';

// Экран аналитики: отображает статистику сильных и слабых тем пользователя.
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ResultsController>();
    final settings = context.watch<SettingsController>();
    final language = settings.language;
    final attempts = controller.attempts;
    final data = _AnalyticsData.from(attempts);

    return Scaffold(
      body: controller.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.zero,
              children: [
                // ── Header ──
                _AnalyticsHeader(language: language),
                // ── Stat cards ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                  child: DashboardWidthClamp(
                    child: Transform.translate(
                      offset: const Offset(0, -24),
                      child: Row(
                        children: [
                          Expanded(
                            child: _SmallStatCard(
                              icon: Icons.emoji_events_rounded,
                              iconColor: const Color(0xFF12B76A),
                              value: '${data.strongCount}',
                              label: language.pick(
                                russian: 'Сильных тем',
                                kazakh: 'Күшті тақырыптар',
                                english: 'Strong topics',
                              ),
                              bgColor: const Color(0xFFECFDF3),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _SmallStatCard(
                              icon: Icons.gps_fixed_rounded,
                              iconColor: const Color(0xFFF04438),
                              value: '${data.weakCount}',
                              label: language.pick(
                                russian: 'Требуют внимания',
                                kazakh: 'Назар аударуды қажет',
                                english: 'Need attention',
                              ),
                              bgColor: const Color(0xFFFEF3F2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // ── Weak topics detail ──
                if (data.weakTopics.isNotEmpty) ...[
                  _SectionTitle(
                    title: language.pick(
                      russian: 'Темы для улучшения',
                      kazakh: 'Жақсартуға арналған тақырыптар',
                      english: 'Topics for improvement',
                    ),
                    icon: Icons.trending_down_rounded,
                    iconColor: const Color(0xFFF04438),
                  ),
                  const SizedBox(height: 12),
                  ...data.weakTopics.map((t) => Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: DashboardWidthClamp(child: _WeakTopicDetailCard(topic: t, language: language)),
                      )),
                ],
                const SizedBox(height: 8),
                // ── By subject ──
                _SectionTitle(
                  title: language.pick(
                    russian: 'По предметам',
                    kazakh: 'Пәндер бойынша',
                    english: 'By subject',
                  ),
                ),
                const SizedBox(height: 12),
                ...data.subjectDetails.map((s) => Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: DashboardWidthClamp(child: _SubjectDetailCard(subject: s)),
                    )),
                // ── Strong topics ──
                if (data.strongTopicsList.isNotEmpty) ...[
                  _SectionTitle(
                    title: language.pick(
                      russian: 'Сильные темы',
                      kazakh: 'Күшті тақырыптар',
                      english: 'Strong topics',
                    ),
                    icon: Icons.trending_up_rounded,
                    iconColor: const Color(0xFF12B76A),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                    child: DashboardWidthClamp(
                      child: AppSurfaceCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: data.strongTopicsList.take(5).map((t) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: _dotColor(t.percent),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(child: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14))),
                                  Icon(Icons.trending_up_rounded, size: 16, color: const Color(0xFF12B76A)),
                                  const SizedBox(width: 6),
                                  Text('${t.percent}%', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFF12B76A))),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                ],
                // ── AI recommendations ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                  child: DashboardWidthClamp(
                    child: _AiRecommendationsCard(language: language),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
    );
  }

  // Возвращает цвет точки индикатора в зависимости от процента успеха.
  Color _dotColor(int percent) {
    if (percent >= 85) return const Color(0xFF12B76A);
    if (percent >= 70) return const Color(0xFF3538CD);
    return const Color(0xFFF79009);
  }
}

// ─────────────────────────────────────────────
class _AnalyticsHeader extends StatelessWidget {
  final AppLanguage language;
  const _AnalyticsHeader({required this.language});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 12, bottom: 40),
      decoration: const BoxDecoration(gradient: AppTheme.brandGradient),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 22),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              language.pick(
                russian: 'Аналитика успеваемости',
                kazakh: 'Үлгерім аналитикасы',
                english: 'Performance analytics',
              ),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              language.pick(
                russian: 'Детальный анализ сильных и слабых тем',
                kazakh: 'Күшті және әлсіз тақырыптардың толық талдауы',
                english: 'Detailed analysis of strengths and weaknesses',
              ),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallStatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;
  final Color bgColor;
  const _SmallStatCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x100E1A33), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: iconColor)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF667085), fontWeight: FontWeight.w600), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final IconData? icon;
  final Color? iconColor;
  const _SectionTitle({required this.title, this.icon, this.iconColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 22, color: iconColor ?? const Color(0xFF6C63FF)),
            const SizedBox(width: 8),
          ],
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
        ],
      ),
    );
  }
}

class _WeakTopicDetailCard extends StatelessWidget {
  final _TopicInfo topic;
  final AppLanguage language;
  const _WeakTopicDetailCard({required this.topic, required this.language});

  @override
  Widget build(BuildContext context) {
    final pColor = topic.percent < 50 ? const Color(0xFFF04438) : const Color(0xFFF79009);
    return AppSurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: pColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                child: Center(
                  child: Text('${topic.percent}%', style: TextStyle(color: pColor, fontWeight: FontWeight.w900, fontSize: 13)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(topic.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    Text(topic.subject, style: const TextStyle(fontSize: 12, color: Color(0xFF667085))),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: const Color(0xFFFFECEA), borderRadius: BorderRadius.circular(8)),
                child: Text(
                  language.pick(russian: 'Слабая', kazakh: 'Әлсіз', english: 'Weak'),
                  style: const TextStyle(color: Color(0xFFD92D20), fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(language.pick(russian: 'Прогресс', kazakh: 'Прогресс', english: 'Progress'),
                  style: const TextStyle(color: Color(0xFF475467), fontWeight: FontWeight.w600, fontSize: 13)),
              const Spacer(),
              Text('${topic.percent}%', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 8),
          AppProgressBar(value: topic.percent / 100, color: pColor, height: 6, backgroundColor: const Color(0xFFF2F4F7)),
          const SizedBox(height: 10),
          Row(
            children: [
              Text('${topic.testCount} ${language.pick(russian: 'тестов пройдено', kazakh: 'тест тапсырылды', english: 'tests taken')}',
                  style: const TextStyle(color: Color(0xFF667085), fontSize: 12)),
              const Spacer(),
              if (topic.trending < 0) ...[
                const Icon(Icons.trending_down_rounded, size: 16, color: Color(0xFFF04438)),
                const SizedBox(width: 4),
                Text(language.pick(russian: 'Снижение', kazakh: 'Төмендеу', english: 'Decrease'),
                    style: const TextStyle(color: Color(0xFFF04438), fontSize: 12, fontWeight: FontWeight.w700)),
              ] else ...[
                const Icon(Icons.trending_up_rounded, size: 16, color: Color(0xFF12B76A)),
                const SizedBox(width: 4),
                Text(language.pick(russian: 'Рост', kazakh: 'Өсу', english: 'Growth'),
                    style: const TextStyle(color: Color(0xFF12B76A), fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SubjectDetailCard extends StatelessWidget {
  final _SubjectInfo subject;
  const _SubjectDetailCard({required this.subject});

  @override
  Widget build(BuildContext context) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text('${subject.avgPercent}%', style: const TextStyle(color: Color(0xFF6C63FF), fontWeight: FontWeight.w900, fontSize: 13)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(subject.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    const Text('Средний балл', style: TextStyle(fontSize: 12, color: Color(0xFF667085))),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...subject.topics.take(4).map((t) {
            final color = t.percent >= 75
                ? const Color(0xFF12B76A)
                : t.percent >= 50
                    ? const Color(0xFF3538CD)
                    : const Color(0xFFF04438);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                      if (t.trending != 0) Icon(t.trending > 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded, size: 14, color: color),
                      const SizedBox(width: 4),
                      Text('${t.percent}%', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: color)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  AppProgressBar(value: t.percent / 100, color: color, height: 5, backgroundColor: const Color(0xFFF2F4F7)),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _AiRecommendationsCard extends StatelessWidget {
  final AppLanguage language;
  const _AiRecommendationsCard({required this.language});

  @override
  Widget build(BuildContext context) {
    final tips = [
      language.pick(
        russian: 'Уделите больше внимания слабым темам - они требуют дополнительной практики',
        kazakh: 'Әлсіз тақырыптарға көбірек көңіл бөліңіз',
        english: 'Focus more on weak topics - they need extra practice',
      ),
      language.pick(
        russian: 'Установлены автоматические напоминания для повторения материала',
        kazakh: 'Материалды қайталау үшін автоматты еске салулар орнатылды',
        english: 'Automatic reminders set for material review',
      ),
      language.pick(
        russian: 'Рекомендуем пройти дополнительные тесты по слабым предметам',
        kazakh: 'Әлсіз пәндер бойынша қосымша тесттер тапсыруды ұсынамыз',
        english: 'We recommend taking extra tests on weak subjects',
      ),
    ];

    return AppSurfaceCard(
      padding: const EdgeInsets.all(20),
      borderColor: const Color(0xFFE0D7FF),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: Color(0xFF6C63FF), size: 22),
              const SizedBox(width: 8),
              Text(
                language.pick(russian: 'Рекомендации AI', kazakh: 'AI ұсыныстары', english: 'AI Recommendations'),
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...tips.map((tip) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Icon(Icons.circle, size: 6, color: Color(0xFF6C63FF)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(tip, style: const TextStyle(fontSize: 13.5, height: 1.4, color: Color(0xFF475467)))),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Data models
// ─────────────────────────────────────────────
class _TopicInfo {
  final String name;
  final String subject;
  final int percent;
  final int testCount;
  final int trending; // -1 down, 0 stable, 1 up
  const _TopicInfo({required this.name, required this.subject, required this.percent, required this.testCount, required this.trending});
}

class _SubjectInfo {
  final String name;
  final int avgPercent;
  final List<_TopicInfo> topics;
  const _SubjectInfo({required this.name, required this.avgPercent, required this.topics});
}

class _AnalyticsData {
  final int strongCount;
  final int weakCount;
  final List<_TopicInfo> weakTopics;
  final List<_TopicInfo> strongTopicsList;
  final List<_SubjectInfo> subjectDetails;

  const _AnalyticsData({
    required this.strongCount,
    required this.weakCount,
    required this.weakTopics,
    required this.strongTopicsList,
    required this.subjectDetails,
  });

  factory _AnalyticsData.from(List<QuizAttemptRecord> attempts) {
    // Group by topic
    final topicMap = <String, _TopicAgg>{};
    for (final a in attempts) {
      final key = a.topicTitle.isEmpty ? '?' : a.topicTitle;
      topicMap.putIfAbsent(key, () => _TopicAgg(a.subjectTitle)).add(a.percent);
    }

    final strong = <_TopicInfo>[];
    final weak = <_TopicInfo>[];
    for (final e in topicMap.entries) {
      final avg = e.value.average;
      final info = _TopicInfo(
        name: e.key,
        subject: e.value.subject,
        percent: avg,
        testCount: e.value.count,
        trending: e.value.trend,
      );
      if (avg >= 75) {
        strong.add(info);
      } else if (avg < 60) {
        weak.add(info);
      }
    }
    strong.sort((a, b) => b.percent.compareTo(a.percent));
    weak.sort((a, b) => a.percent.compareTo(b.percent));

    // Group by subject
    final subjectMap = <String, List<_TopicInfo>>{};
    for (final e in topicMap.entries) {
      final subj = e.value.subject.isEmpty ? '?' : e.value.subject;
      subjectMap.putIfAbsent(subj, () => []).add(
        _TopicInfo(name: e.key, subject: subj, percent: e.value.average, testCount: e.value.count, trending: e.value.trend),
      );
    }
    final subjects = subjectMap.entries.map((e) {
      final allScores = e.value.map((t) => t.percent);
      final avg = allScores.isEmpty ? 0 : (allScores.reduce((a, b) => a + b) / math.max(1, allScores.length)).round();
      return _SubjectInfo(name: e.key, avgPercent: avg, topics: e.value);
    }).toList()
      ..sort((a, b) => b.avgPercent.compareTo(a.avgPercent));

    return _AnalyticsData(
      strongCount: strong.length,
      weakCount: weak.length,
      weakTopics: weak,
      strongTopicsList: strong,
      subjectDetails: subjects,
    );
  }
}

// Класс для агрегации статистики по теме.
class _TopicAgg {
  final String subject;
  final List<int> _scores = [];
  _TopicAgg(this.subject);
  void add(int score) => _scores.add(score);
  int get count => _scores.length;
  int get average => _scores.isEmpty ? 0 : (_scores.reduce((a, b) => a + b) / math.max(1, _scores.length)).round();
  int get trend {
    if (_scores.length < 2) return 0;
    return _scores.last >= _scores[_scores.length - 2] ? 1 : -1;
  }
}
