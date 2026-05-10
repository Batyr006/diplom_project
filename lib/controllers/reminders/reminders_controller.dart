import 'package:flutter/foundation.dart';

import '../../models/reminder_item.dart';
import '../../models/reminder_preferences.dart';
import '../../services/reminders/reminders_service.dart';

// Контроллер напоминаний. Управляет списком уведомлений о повторении материала.
class RemindersController extends ChangeNotifier {
  static const int strongResultThreshold = 70;

  RemindersController({
    RemindersService? service,
    bool autoLoad = true,
    Iterable<ReminderItem> initialItems = const <ReminderItem>[],
  }) : _service = service ?? RemindersService() {
    _items.addAll(initialItems);
    if (autoLoad) {
      loadReminders();
    }
  }

  final RemindersService _service;
  final List<ReminderItem> _items = [];
  ReminderPreferences _preferences = const ReminderPreferences.defaults();
  bool _preferencesLoaded = false;
  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;
  ReminderPreferences get preferences => _preferences;

  List<ReminderItem> get reminders {
    final active = _items.where((item) => !item.isDeleted).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final deleted = _items.where((item) => item.isDeleted).toList()
      ..sort((a, b) {
        final aDate = a.deletedAt ?? a.createdAt;
        final bDate = b.deletedAt ?? b.createdAt;
        return bDate.compareTo(aDate);
      });

    return List.unmodifiable([...active, ...deleted]);
  }

  List<String> get subjectTitles {
    final subjects =
        reminders
            .map((item) => item.subjectTitle.trim())
            .where((title) => title.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return List.unmodifiable(subjects);
  }

  void clearState() {
    _items.clear();
    _preferences = const ReminderPreferences.defaults();
    _preferencesLoaded = false;
    _isLoading = false;
    _error = null;
    notifyListeners();
  }

  // Загружает список напоминаний и пользовательские настройки (review hour и т.д.) с сервера.
  Future<void> loadReminders() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _loadPreferences();
      final items = await _service.fetchReminders();
      _items
        ..clear()
        ..addAll(items);
    } catch (e) {
      _items.clear();
      _error = 'Не удалось загрузить напоминания';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  ReminderItem? findActiveByTopicId(String topicId) {
    for (final item in _items) {
      if (!item.isDeleted && item.topicId == topicId) {
        return item;
      }
    }
    return null;
  }

  bool canStartQuizForTopic(String topicId) {
    final reminder = findActiveByTopicId(topicId);
    if (reminder == null) return true;
    return reminder.attemptsRemaining > 0;
  }

  String buildQuizLimitMessage(String topicId) {
    final reminder = findActiveByTopicId(topicId);
    if (reminder == null) {
      return 'Тест доступен.';
    }
    if (reminder.attemptsRemaining > 0) {
      return 'Осталось попыток: ${reminder.attemptsRemaining} из ${reminder.maxAttempts}.';
    }
    return 'Лимит тестов по этой теме исчерпан. Открой напоминания и создай новый цикл позже.';
  }

  // Создает напоминание автоматически после прохождения теста. Расчитывает дату следующего повторения.
  Future<ReminderItem> createAutoReminder({
    required String subjectId,
    required String subjectTitle,
    required String topicId,
    required String topicTitle,
    required int percent,
  }) async {
    await _ensurePreferencesLoaded();
    final now = DateTime.now();
    final dueDate = _suggestDateTime(
      percent >= strongResultThreshold
          ? now.add(Duration(days: _preferences.defaultAfterPassedDays))
          : now.add(Duration(days: _preferences.defaultAfterFailedDays)),
    );

    final existingIndex = _items.indexWhere(
      (item) => !item.isDeleted && item.topicId == topicId,
    );

    final outcome = percent >= strongResultThreshold
        ? ReminderOutcome.passed
        : ReminderOutcome.failed;

    final currentAttempts = existingIndex == -1
        ? 0
        : _items[existingIndex].attemptsUsed;
    final maxAttempts = _preferences.defaultMaxAttempts;
    final nextAttempts = currentAttempts >= maxAttempts
        ? maxAttempts
        : currentAttempts + 1;

    final draft = ReminderItem(
      id: existingIndex == -1
          ? 'draft_${now.microsecondsSinceEpoch}'
          : _items[existingIndex].id,
      subjectId: subjectId,
      subjectTitle: subjectTitle,
      topicId: topicId,
      topicTitle: topicTitle,
      dueDate: dueDate,
      sourceType: ReminderSourceType.auto,
      status: ReminderStatus.active,
      outcome: outcome,
      maxAttempts: maxAttempts,
      attemptsUsed: nextAttempts,
      lastQuizPercent: percent,
      repeatEnabled: false,
      repeatDays: const <int>[],
      createdAt: existingIndex == -1 ? now : _items[existingIndex].createdAt,
      deletedAt: null,
      lastNotifiedAt: null,
    );

    final saved = existingIndex == -1
        ? await _service.createReminder(draft)
        : await _service.updateReminder(draft);

    if (existingIndex == -1) {
      _items.add(saved);
    } else {
      _items[existingIndex] = saved;
    }

    notifyListeners();
    return saved;
  }

  // Позволяет пользователю вручную создать напоминание по любой теме.
  Future<ReminderItem> createManualReminder({
    required String title,
    String? subjectTitle,
    DateTime? dueDate,
  }) async {
    await _ensurePreferencesLoaded();
    final now = DateTime.now();
    final draft = ReminderItem(
      id: 'draft_${now.microsecondsSinceEpoch}',
      subjectId: null,
      subjectTitle: (subjectTitle ?? '').trim(),
      topicId: null,
      topicTitle: title.trim(),
      dueDate:
          dueDate ??
          _suggestDateTime(
            now.add(Duration(days: _preferences.defaultManualDays)),
          ),
      sourceType: ReminderSourceType.manual,
      status: ReminderStatus.active,
      outcome: ReminderOutcome.notTested,
      maxAttempts: _preferences.defaultMaxAttempts,
      attemptsUsed: 0,
      lastQuizPercent: null,
      repeatEnabled: false,
      repeatDays: const <int>[],
      createdAt: now,
      deletedAt: null,
      lastNotifiedAt: null,
    );

    final saved = await _service.createReminder(draft);
    _items.add(saved);
    notifyListeners();
    return saved;
  }

  Future<void> updateReminderDate(
    String reminderId,
    DateTime newDate, {
    ReminderSourceType? sourceType,
    bool? repeatEnabled,
    List<int>? repeatDays,
  }) async {
    final index = _items.indexWhere((item) => item.id == reminderId);
    if (index == -1) return;

    final updated = _items[index].copyWith(
      dueDate: newDate,
      sourceType: sourceType,
      repeatEnabled: repeatEnabled,
      repeatDays: repeatDays,
    );
    final saved = await _service.updateReminder(updated);
    _items[index] = saved;
    notifyListeners();
  }

  // Удаляет напоминание (помечает как удаленное в БД).
  Future<void> deleteReminder(String reminderId) async {
    final index = _items.indexWhere((item) => item.id == reminderId);
    if (index == -1) return;

    final updated = _items[index].copyWith(
      status: ReminderStatus.deleted,
      deletedAt: DateTime.now(),
    );
    final saved = await _service.updateReminder(updated);
    _items[index] = saved;
    notifyListeners();
  }

  DateTime _suggestDateTime(DateTime base) {
    return DateTime(
      base.year,
      base.month,
      base.day,
      _preferences.reviewHour,
      _preferences.reviewMinute,
    );
  }

  Future<void> _ensurePreferencesLoaded() async {
    if (_preferencesLoaded) return;
    await _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      _preferences = await _service.fetchPreferences();
    } catch (_) {
      _preferences = const ReminderPreferences.defaults();
    } finally {
      _preferencesLoaded = true;
    }
  }
}
