import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../controllers/reminders/reminders_controller.dart';
import '../../../controllers/settings/settings_controller.dart';
import '../../../models/app_language.dart';
import '../../../models/reminder_item.dart';
import '../../../models/topic.dart';
import '../../../routes/routes.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/app_primitives.dart';
import '../../widgets/dashboard/dashboard_widgets.dart';

enum _ReminderPresetFilter { newest, today, week, month, history }

class _ReminderEditResult {
  const _ReminderEditResult({
    required this.dueDate,
    required this.repeatEnabled,
    required this.repeatDays,
  });

  final DateTime dueDate;
  final bool repeatEnabled;
  final List<int> repeatDays;
}

// Экран напоминаний. Показывает список тем, которые нужно повторить, и позволяет добавлять новые.
class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  _ReminderPresetFilter _preset = _ReminderPresetFilter.newest;
  final String _subjectFilter = '';

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<RemindersController>();
    final settings = context.watch<SettingsController>();
    final t = settings.strings;
    final language = settings.language;
    final reminders = _applyFilters(controller.reminders);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: controller.isLoading
          ? const Center(child: CircularProgressIndicator())
          : controller.error != null
          ? Center(
              child: Text(
                controller.error!,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: colorScheme.error),
              ),
            )
          : Column(
              children: [
                DashboardPageHeader(
                  title: language.pick(
                    russian: 'Напоминания',
                    kazakh: 'Еске салулар',
                    english: 'Reminders',
                  ),
                  subtitle: language.pick(
                    russian: 'Не забывайте повторять материал',
                    kazakh: 'Материалды қайталауды ұмытпаңыз',
                    english: 'Don\'t forget to review materials',
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: DashboardWidthClamp(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          DashboardFilterPill(
                            label: _presetLabel(
                              language,
                              _ReminderPresetFilter.newest,
                            ),
                            selected: _preset == _ReminderPresetFilter.newest,
                            onTap: () => setState(() {
                              _preset = _ReminderPresetFilter.newest;
                            }),
                          ),
                          DashboardFilterPill(
                            label: _presetLabel(
                              language,
                              _ReminderPresetFilter.today,
                            ),
                            selected: _preset == _ReminderPresetFilter.today,
                            onTap: () => setState(() {
                              _preset = _ReminderPresetFilter.today;
                            }),
                          ),
                          DashboardFilterPill(
                            label: _presetLabel(
                              language,
                              _ReminderPresetFilter.week,
                            ),
                            selected: _preset == _ReminderPresetFilter.week,
                            onTap: () => setState(() {
                              _preset = _ReminderPresetFilter.week;
                            }),
                          ),
                          DashboardFilterPill(
                            label: _presetLabel(
                              language,
                              _ReminderPresetFilter.month,
                            ),
                            selected: _preset == _ReminderPresetFilter.month,
                            onTap: () => setState(() {
                              _preset = _ReminderPresetFilter.month;
                            }),
                          ),
                          DashboardFilterPill(
                            label: _presetLabel(
                              language,
                              _ReminderPresetFilter.history,
                            ),
                            selected: _preset == _ReminderPresetFilter.history,
                            onTap: () => setState(() {
                              _preset = _ReminderPresetFilter.history;
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: reminders.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              _emptyText(language),
                              style: Theme.of(context).textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: reminders.length,
                          itemBuilder: (context, index) {
                            final reminder = reminders[index];
                            return DashboardWidthClamp(
                              child: _ReminderCard(
                                reminder: reminder,
                                language: language,
                                onTap: reminder.canOpenTopic
                                    ? () => _openTopic(context, reminder)
                                    : null,
                                onEdit: reminder.isDeleted
                                    ? null
                                    : () => _changeDateTime(context, reminder),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateReminderSheet(context),
        icon: const Icon(Icons.add),
        label: Text(t['add']),
      ),
    );
  }

  String _presetLabel(AppLanguage language, _ReminderPresetFilter preset) {
    switch (preset) {
      case _ReminderPresetFilter.newest:
        return language.pick(russian: 'Новые', kazakh: 'Жаңа', english: 'New');
      case _ReminderPresetFilter.today:
        return language.pick(
          russian: 'Сегодня',
          kazakh: 'Бүгін',
          english: 'Today',
        );
      case _ReminderPresetFilter.week:
        return language.pick(
          russian: 'Неделя',
          kazakh: 'Апта',
          english: 'Week',
        );
      case _ReminderPresetFilter.month:
        return language.pick(russian: 'Месяц', kazakh: 'Ай', english: 'Month');
      case _ReminderPresetFilter.history:
        return language.pick(
          russian: 'История',
          kazakh: 'Тарих',
          english: 'History',
        );
    }
  }

  String _emptyText(AppLanguage language) {
    switch (_preset) {
      case _ReminderPresetFilter.today:
        return language.pick(
          russian: 'На сегодня напоминаний нет.',
          kazakh: 'Бүгінге еске салу жоқ.',
          english: 'There are no reminders for today.',
        );
      case _ReminderPresetFilter.week:
        return language.pick(
          russian: 'На эту неделю напоминаний нет.',
          kazakh: 'Осы аптаға еске салу жоқ.',
          english: 'There are no reminders for this week.',
        );
      case _ReminderPresetFilter.month:
        return language.pick(
          russian: 'На этот месяц напоминаний нет.',
          kazakh: 'Осы айға еске салу жоқ.',
          english: 'There are no reminders for this month.',
        );
      case _ReminderPresetFilter.history:
        return language.pick(
          russian: 'История напоминаний пока пустая.',
          kazakh: 'Еске салу тарихы әзірге бос.',
          english: 'Reminder history is empty so far.',
        );
      case _ReminderPresetFilter.newest:
        return language.pick(
          russian:
              'Пока нет напоминаний. Они создаются автоматически после теста или вручную.',
          kazakh:
              'Әзірге еске салулар жоқ. Олар тесттен кейін автоматты түрде немесе қолмен жасалады.',
          english:
              'There are no reminders yet. They appear automatically after quizzes or can be created manually.',
        );
    }
  }

  // Фильтрует список напоминаний в зависимости от выбранной вкладки (Сегодня, Неделя, Месяц и т.д.)
  List<ReminderItem> _applyFilters(List<ReminderItem> items) {
    final now = DateTime.now();

    return items.where((item) {
      if (_subjectFilter.isNotEmpty && item.subjectTitle != _subjectFilter) {
        return false;
      }

      switch (_preset) {
        case _ReminderPresetFilter.newest:
          return !item.isDeleted;
        case _ReminderPresetFilter.today:
          if (item.isDeleted) return false;
          return _isSameDay(item.dueDate, now);
        case _ReminderPresetFilter.week:
          if (item.isDeleted) return false;
          final lastDay = now.add(const Duration(days: 7));
          return item.dueDate.isAfter(
                now.subtract(const Duration(minutes: 1)),
              ) &&
              item.dueDate.isBefore(lastDay);
        case _ReminderPresetFilter.month:
          if (item.isDeleted) return false;
          return item.dueDate.year == now.year &&
              item.dueDate.month == now.month;
        case _ReminderPresetFilter.history:
          return item.isDeleted;
      }
    }).toList();
  }

  // Открывает Bottom Sheet (шторку) для создания нового ручного напоминания
  Future<void> _showCreateReminderSheet(BuildContext context) async {
    final titleController = TextEditingController();
    final subjectController = TextEditingController();
    final language = context.read<SettingsController>().language;
    final t = context.read<SettingsController>().strings;
    final preferences = context.read<RemindersController>().preferences;
    DateTime selectedDate = DateTime.now().add(
      Duration(days: preferences.defaultManualDays),
    );
    TimeOfDay selectedTime = TimeOfDay(
      hour: preferences.reviewHour,
      minute: preferences.reviewMinute,
    );
    bool isSaving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            Future<void> pickDateTime() async {
              final date = await showDatePicker(
                context: sheetContext,
                initialDate: selectedDate,
                firstDate: DateTime.now().subtract(const Duration(days: 1)),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (date == null || !sheetContext.mounted) return;

              final time = await showTimePicker(
                context: sheetContext,
                initialTime: selectedTime,
              );
              if (time == null) return;

              setSheetState(() {
                selectedDate = date;
                selectedTime = time;
              });
            }

            Future<void> submit() async {
              if (isSaving) return;
              final title = titleController.text.trim();
              if (title.isEmpty) return;

              setSheetState(() => isSaving = true);
              final dueDate = DateTime(
                selectedDate.year,
                selectedDate.month,
                selectedDate.day,
                selectedTime.hour,
                selectedTime.minute,
              );

              await context.read<RemindersController>().createManualReminder(
                title: title,
                subjectTitle: subjectController.text.trim(),
                dueDate: dueDate,
              );

              if (!sheetContext.mounted) return;
              Navigator.of(sheetContext).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    language.pick(
                      russian: 'Напоминание добавлено.',
                      kazakh: 'Еске салу қосылды.',
                      english: 'Reminder added.',
                    ),
                  ),
                  backgroundColor: Colors.green,
                ),
              );
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    language.pick(
                      russian: 'Новое напоминание',
                      kazakh: 'Жаңа еске салу',
                      english: 'New reminder',
                    ),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      labelText: language.pick(
                        russian: 'Название',
                        kazakh: 'Атауы',
                        english: 'Title',
                      ),
                      hintText: language.pick(
                        russian: 'Например, повторить интегралы',
                        kazakh: 'Мысалы, интегралдарды қайталау',
                        english: 'For example, review integrals',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: subjectController,
                    decoration: InputDecoration(
                      labelText: t['subject'],
                      hintText: language.pick(
                        russian: 'Необязательно',
                        kazakh: 'Міндетті емес',
                        english: 'Optional',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: pickDateTime,
                    icon: const Icon(Icons.schedule_rounded),
                    label: Text(
                      _formatDateTime(
                        context,
                        DateTime(
                          selectedDate.year,
                          selectedDate.month,
                          selectedDate.day,
                          selectedTime.hour,
                          selectedTime.minute,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: submit,
                      child: Text(
                        isSaving
                            ? language.pick(
                                russian: 'Сохраняем...',
                                kazakh: 'Сақталып жатыр...',
                                english: 'Saving...',
                              )
                            : t['save'],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _changeDateTime(
    BuildContext context,
    ReminderItem reminder,
  ) async {
    final language = context.read<SettingsController>().language;
    final result = await showModalBottomSheet<_ReminderEditResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: false,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReminderEditorSheet(
        reminder: reminder,
        language: language,
        onDelete: () async {
          Navigator.of(context).pop();
          await _deleteReminder(context, reminder);
        },
      ),
    );

    if (result == null || !context.mounted) return;
    await context.read<RemindersController>().updateReminderDate(
      reminder.id,
      result.dueDate,
      sourceType: ReminderSourceType.manual,
      repeatEnabled: result.repeatEnabled,
      repeatDays: result.repeatDays,
    );
  }

  Future<void> _deleteReminder(
    BuildContext context,
    ReminderItem reminder,
  ) async {
    final language = context.read<SettingsController>().language;
    await context.read<RemindersController>().deleteReminder(reminder.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          language.pick(
            russian: 'Напоминание перенесено в историю.',
            kazakh: 'Еске салу тарихқа ауыстырылды.',
            english: 'Reminder moved to history.',
          ),
        ),
        backgroundColor: Colors.green,
      ),
    );
  }

  // Переходит на экран конкретной темы (чтобы начать изучение), если она привязана к напоминанию
  void _openTopic(BuildContext context, ReminderItem reminder) {
    final language = context.read<SettingsController>().language;
    if (!reminder.canOpenTopic ||
        reminder.topicId == null ||
        reminder.subjectId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            language.pick(
              russian: 'У этого напоминания нет связанной темы для открытия.',
              kazakh: 'Бұл еске салуда ашылатын тақырып байланыстырылмаған.',
              english: 'This reminder has no linked topic to open.',
            ),
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final topic = Topic(
      id: reminder.topicId!,
      subjectId: reminder.subjectId!,
      title: reminder.topicTitle,
      createdAt: reminder.createdAt,
    );

    context.push(
      '${Routes.subjects}/${reminder.subjectId}/${Routes.topic}',
      extra: {
        'topic': topic,
        'subjectTitle': reminder.subjectTitle,
        'subjectId': reminder.subjectId!,
      },
    );
  }

  bool _isSameDay(DateTime left, DateTime right) {
    return left.year == right.year &&
        left.month == right.month &&
        left.day == right.day;
  }

  static String _formatDateTime(BuildContext context, DateTime date) {
    final localizations = MaterialLocalizations.of(context);
    final use24h = MediaQuery.maybeOf(context)?.alwaysUse24HourFormat ?? true;
    final day = localizations.formatShortDate(date);
    final time = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
      alwaysUse24HourFormat: use24h,
    );
    return '$day  $time';
  }
}

// Карточка одного напоминания. Показывает название, предмет, прогресс и время.
class _ReminderCard extends StatelessWidget {
  final ReminderItem reminder;
  final AppLanguage language;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;

  const _ReminderCard({
    required this.reminder,
    required this.language,
    this.onTap,
    this.onEdit,
  });

  Color _subjectAccent() {
    final colors = [
      const Color(0xFF377DFF),
      const Color(0xFFB041FF),
      const Color(0xFFFF6B00),
      const Color(0xFF00C853),
    ];
    final hash = reminder.subjectTitle.hashCode;
    return colors[hash.abs() % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final accentColor = _subjectAccent();
    final progress = (reminder.lastQuizPercent ?? 0) / 100.0;

    Color progressColor = Colors.green;
    if (progress < 0.5) {
      progressColor = Colors.red;
    } else if (progress < 0.8) {
      progressColor = Colors.orange;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AppSurfaceCard(
        onTap: onTap,
        radius: 24,
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Row(
              children: [
                AppIconBadge(
                  icon: Icons.menu_book_rounded,
                  size: 52,
                  iconSize: 24,
                  backgroundColor: accentColor,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reminder.topicTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        reminder.subjectTitle,
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                if (reminder.sourceType == ReminderSourceType.auto) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF4FF),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Auto',
                      style: TextStyle(
                        color: Color(0xFF3538CD),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                IconButton(
                  onPressed: onEdit,
                  icon: Icon(
                    Icons.edit_outlined,
                    color: colorScheme.onSurfaceVariant,
                    size: 22,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  _formatDateOnly(context, reminder.dueDate),
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  Icons.access_time_rounded,
                  size: 16,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  _formatTimeOnly(context, reminder.dueDate),
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: AppProgressBar(
                    value: progress,
                    color: progressColor,
                    height: 8,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${(progress * 100).round()}%',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDateOnly(BuildContext context, DateTime date) {
    final localizations = MaterialLocalizations.of(context);
    return localizations.formatShortDate(date);
  }

  static String _formatTimeOnly(BuildContext context, DateTime date) {
    return TimeOfDay.fromDateTime(date).format(context);
  }
}

// ─────────────────────────────────────────────
// Modern reminder editor bottom sheet
// ─────────────────────────────────────────────
// Всплывающее окно (Bottom Sheet) для редактирования существующего напоминания
class _ReminderEditorSheet extends StatefulWidget {
  final ReminderItem reminder;
  final AppLanguage language;
  final VoidCallback onDelete;

  const _ReminderEditorSheet({
    required this.reminder,
    required this.language,
    required this.onDelete,
  });

  @override
  State<_ReminderEditorSheet> createState() => _ReminderEditorSheetState();
}

class _ReminderEditorSheetState extends State<_ReminderEditorSheet> {
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  bool _repeat = false;
  final Set<int> _repeatDays = {}; // 0=Sun,1=Mon...6=Sat

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.reminder.dueDate;
    _selectedTime = TimeOfDay.fromDateTime(widget.reminder.dueDate);
    _repeat = widget.reminder.repeatEnabled;
    _repeatDays.addAll(widget.reminder.repeatDays);
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null) setState(() => _selectedDate = date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (time != null) setState(() => _selectedTime = time);
  }

  void _save() {
    final repeatDays = _repeat
        ? (_repeatDays.isEmpty
              ? <int>[_appWeekday(_selectedDate)]
              : (_repeatDays.toList()..sort()))
        : <int>[];
    final result = _ReminderEditResult(
      dueDate: DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      ),
      repeatEnabled: _repeat,
      repeatDays: repeatDays,
    );
    Navigator.of(context).pop(result);
  }

  int _appWeekday(DateTime date) =>
      date.weekday == DateTime.sunday ? 0 : date.weekday;

  @override
  Widget build(BuildContext context) {
    final lang = widget.language;
    final reminder = widget.reminder;
    final percent = reminder.lastQuizPercent;
    final progressColor = (percent ?? 0) >= 75
        ? const Color(0xFF12B76A)
        : (percent ?? 0) >= 50
        ? const Color(0xFFF79009)
        : const Color(0xFFF04438);

    final dayLabels = [
      lang.pick(russian: 'Вс', kazakh: 'Жс', english: 'Su'),
      lang.pick(russian: 'Пн', kazakh: 'Дс', english: 'Mo'),
      lang.pick(russian: 'Вт', kazakh: 'Сс', english: 'Tu'),
      lang.pick(russian: 'Ср', kazakh: 'Ср', english: 'We'),
      lang.pick(russian: 'Чт', kazakh: 'Бс', english: 'Th'),
      lang.pick(russian: 'Пт', kazakh: 'Жм', english: 'Fr'),
      lang.pick(russian: 'Сб', kazakh: 'Сн', english: 'Sa'),
    ];

    final dateStr =
        '${_selectedDate.day.toString().padLeft(2, '0')}.${_selectedDate.month.toString().padLeft(2, '0')}.${_selectedDate.year}';
    final timeStr =
        '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}';

    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      height: MediaQuery.of(context).size.height * 0.92,
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // ── Gradient header ──
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.of(context).padding.top + 18,
              20,
              24,
            ),
            decoration: const BoxDecoration(
              gradient: AppTheme.brandGradient,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Row(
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
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    lang.pick(
                      russian: 'Редактировать\nнапоминание',
                      kazakh: 'Еске салуды\nөңдеу',
                      english: 'Edit\nreminder',
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 22,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // ── Scrollable body ──
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                // ── Topic info card ──
                _EditorCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              gradient: AppTheme.brandGradient,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.notifications_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  reminder.topicTitle.isEmpty
                                      ? '—'
                                      : reminder.topicTitle,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ).copyWith(color: colorScheme.onSurface),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  reminder.subjectTitle.isEmpty
                                      ? '—'
                                      : reminder.subjectTitle,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (percent != null) ...[
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Text(
                              lang.pick(
                                russian: 'Последний результат',
                                kazakh: 'Соңғы нәтиже',
                                english: 'Last result',
                              ),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '$percent%',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: progressColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        AppProgressBar(
                          value: percent / 100,
                          color: progressColor,
                          height: 6,
                          backgroundColor: colorScheme.surfaceContainerHighest,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // ── Date & Time card ──
                _EditorCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lang.pick(
                          russian: 'Дата и время',
                          kazakh: 'Күні мен уақыты',
                          english: 'Date and time',
                        ),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        lang.pick(
                          russian: 'Дата',
                          kazakh: 'Күні',
                          english: 'Date',
                        ),
                        style: TextStyle(
                          fontSize: 13,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: _pickDate,
                        child: _StyledField(
                          icon: Icons.calendar_today_rounded,
                          text: dateStr,
                          trailing: Icons.date_range_rounded,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        lang.pick(
                          russian: 'Время',
                          kazakh: 'Уақыт',
                          english: 'Time',
                        ),
                        style: TextStyle(
                          fontSize: 13,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: _pickTime,
                        child: _StyledField(
                          icon: Icons.access_time_rounded,
                          text: timeStr,
                          trailing: Icons.access_time_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // ── Repeat section ──
                _EditorCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              lang.pick(
                                russian: 'Повторять',
                                kazakh: 'Қайталау',
                                english: 'Repeat',
                              ),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                          Switch(
                            value: _repeat,
                            onChanged: (v) => setState(() {
                              _repeat = v;
                              if (v && _repeatDays.isEmpty) {
                                _repeatDays.add(_appWeekday(_selectedDate));
                              }
                              if (!v) {
                                _repeatDays.clear();
                              }
                            }),
                            activeThumbColor: AppTheme.primary,
                          ),
                        ],
                      ),
                      if (_repeat) ...[
                        const SizedBox(height: 8),
                        Text(
                          lang.pick(
                            russian: 'Дни недели',
                            kazakh: 'Апта күндері',
                            english: 'Days of week',
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: List.generate(7, (i) {
                            final selected = _repeatDays.contains(i);
                            return Material(
                              color: Colors.transparent,
                              shape: const CircleBorder(),
                              child: InkWell(
                                onTap: () {
                                  setState(() {
                                    if (selected) {
                                      _repeatDays.remove(i);
                                    } else {
                                      _repeatDays.add(i);
                                    }
                                  });
                                },
                                customBorder: const CircleBorder(),
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppTheme.primary
                                        : colorScheme.surfaceContainerHighest,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      dayLabels[i],
                                      style: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : colorScheme.onSurfaceVariant,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // ── Auto reminder info ──
                if (reminder.sourceType == ReminderSourceType.auto)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFF232132)
                          : const Color(0xFFF1ECFF),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: colorScheme.outline.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.notifications_active_rounded,
                          color: AppTheme.primary,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lang.pick(
                                  russian: 'Автоматическое напоминание',
                                  kazakh: 'Автоматты еске салу',
                                  english: 'Automatic reminder',
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                lang.pick(
                                  russian:
                                      'Это напоминание создано AI на основе вашей успеваемости. Рекомендуется повторить материал для улучшения результатов.',
                                  kazakh:
                                      'Бұл еске салу AI арқылы сіздің үлгерімңізге негізделіп жасалған.',
                                  english:
                                      'This reminder was created by AI based on your performance. Review recommended.',
                                ),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: colorScheme.onSurfaceVariant,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 20),
                // ── Delete button ──
                GestureDetector(
                  onTap: widget.onDelete,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3F2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.delete_outline_rounded,
                          color: Color(0xFFF04438),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          lang.pick(
                            russian: 'Удалить напоминание',
                            kazakh: 'Еске салуды жою',
                            english: 'Delete reminder',
                          ),
                          style: const TextStyle(
                            color: Color(0xFFF04438),
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
          // ── Bottom buttons ──
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              8,
              16,
              MediaQuery.of(context).padding.bottom + 16,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      lang.pick(
                        russian: 'Отмена',
                        kazakh: 'Болдырмау',
                        english: 'Cancel',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: AppTheme.brandGradient,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _save,
                        borderRadius: BorderRadius.circular(16),
                        child: Center(
                          child: Text(
                            lang.pick(
                              russian: 'Сохранить',
                              kazakh: 'Сақтау',
                              english: 'Save',
                            ),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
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

class _EditorCard extends StatelessWidget {
  final Widget child;
  const _EditorCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colorScheme.outlineVariant),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080E1A33),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _StyledField extends StatelessWidget {
  final IconData icon;
  final String text;
  final IconData trailing;
  const _StyledField({
    required this.icon,
    required this.text,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
          ),
          Icon(trailing, size: 20, color: colorScheme.onSurfaceVariant),
        ],
      ),
    );
  }
}
