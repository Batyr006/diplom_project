import 'package:flutter/foundation.dart';

enum ReminderSourceType { auto, manual }

enum ReminderStatus { active, deleted }

enum ReminderOutcome { notTested, passed, failed }

ReminderSourceType reminderSourceTypeFromString(String? raw) {
  switch (raw?.trim().toLowerCase()) {
    case 'manual':
      return ReminderSourceType.manual;
    default:
      return ReminderSourceType.auto;
  }
}

ReminderStatus reminderStatusFromString(String? raw) {
  switch (raw?.trim().toLowerCase()) {
    case 'deleted':
      return ReminderStatus.deleted;
    default:
      return ReminderStatus.active;
  }
}

ReminderOutcome reminderOutcomeFromString(String? raw) {
  switch (raw?.trim().toLowerCase()) {
    case 'passed':
      return ReminderOutcome.passed;
    case 'failed':
      return ReminderOutcome.failed;
    default:
      return ReminderOutcome.notTested;
  }
}

extension ReminderSourceTypeX on ReminderSourceType {
  String get value {
    switch (this) {
      case ReminderSourceType.auto:
        return 'auto';
      case ReminderSourceType.manual:
        return 'manual';
    }
  }
}

extension ReminderStatusX on ReminderStatus {
  String get value {
    switch (this) {
      case ReminderStatus.active:
        return 'active';
      case ReminderStatus.deleted:
        return 'deleted';
    }
  }
}

extension ReminderOutcomeX on ReminderOutcome {
  String get value {
    switch (this) {
      case ReminderOutcome.notTested:
        return 'not_tested';
      case ReminderOutcome.passed:
        return 'passed';
      case ReminderOutcome.failed:
        return 'failed';
    }
  }
}

// Модель напоминания. Содержит дату повторения, статус и информацию о теме.
@immutable
class ReminderItem {
  final String id;
  final String? subjectId;
  final String subjectTitle;
  final String? topicId;
  final String topicTitle;
  final DateTime dueDate;
  final ReminderSourceType sourceType;
  final ReminderStatus status;
  final ReminderOutcome outcome;
  final int maxAttempts;
  final int attemptsUsed;
  final int? lastQuizPercent;
  final bool repeatEnabled;
  final List<int> repeatDays;
  final DateTime createdAt;
  final DateTime? deletedAt;
  final DateTime? lastNotifiedAt;

  const ReminderItem({
    required this.id,
    required this.subjectId,
    required this.subjectTitle,
    required this.topicId,
    required this.topicTitle,
    required this.dueDate,
    required this.sourceType,
    required this.status,
    required this.outcome,
    required this.maxAttempts,
    required this.attemptsUsed,
    required this.lastQuizPercent,
    required this.repeatEnabled,
    required this.repeatDays,
    required this.createdAt,
    required this.deletedAt,
    required this.lastNotifiedAt,
  });

  // Вычисляет, сколько попыток теста осталось для этого напоминания.
  int get attemptsRemaining {
    final remaining = maxAttempts - attemptsUsed;
    return remaining < 0 ? 0 : remaining;
  }

  bool get isDeleted => status == ReminderStatus.deleted;

  bool get canOpenTopic {
    return !isDeleted && topicId != null && topicId!.trim().isNotEmpty;
  }

  // Создает копию объекта с измененными полями (необходимо для обновления состояния).
  ReminderItem copyWith({
    DateTime? dueDate,
    ReminderSourceType? sourceType,
    ReminderStatus? status,
    ReminderOutcome? outcome,
    int? maxAttempts,
    int? attemptsUsed,
    int? lastQuizPercent,
    bool? repeatEnabled,
    List<int>? repeatDays,
    DateTime? deletedAt,
    DateTime? lastNotifiedAt,
  }) {
    return ReminderItem(
      id: id,
      subjectId: subjectId,
      subjectTitle: subjectTitle,
      topicId: topicId,
      topicTitle: topicTitle,
      dueDate: dueDate ?? this.dueDate,
      sourceType: sourceType ?? this.sourceType,
      status: status ?? this.status,
      outcome: outcome ?? this.outcome,
      maxAttempts: maxAttempts ?? this.maxAttempts,
      attemptsUsed: attemptsUsed ?? this.attemptsUsed,
      lastQuizPercent: lastQuizPercent ?? this.lastQuizPercent,
      repeatEnabled: repeatEnabled ?? this.repeatEnabled,
      repeatDays: repeatDays ?? this.repeatDays,
      createdAt: createdAt,
      deletedAt: deletedAt ?? this.deletedAt,
      lastNotifiedAt: lastNotifiedAt ?? this.lastNotifiedAt,
    );
  }

  // Превращает JSON-ответ от сервера в объект ReminderItem.
  factory ReminderItem.fromJson(Map<String, dynamic> json) {
    return ReminderItem(
      id: json['id'] as String,
      subjectId: json['subject_id'] as String?,
      subjectTitle: (json['subject_title'] as String?) ?? '',
      topicId: json['topic_id'] as String?,
      topicTitle: (json['topic_title'] as String?) ?? '',
      dueDate: DateTime.parse(json['due_at'] as String),
      sourceType: reminderSourceTypeFromString(json['source_type'] as String?),
      status: reminderStatusFromString(json['status'] as String?),
      outcome: reminderOutcomeFromString(json['outcome'] as String?),
      maxAttempts: json['max_attempts'] as int? ?? 5,
      attemptsUsed: json['attempts_used'] as int? ?? 0,
      lastQuizPercent: json['last_quiz_percent'] as int?,
      repeatEnabled: json['repeat_enabled'] as bool? ?? false,
      repeatDays: _parseRepeatDays(json['repeat_days']),
      createdAt: DateTime.parse(json['created_at'] as String),
      deletedAt: json['deleted_at'] == null
          ? null
          : DateTime.parse(json['deleted_at'] as String),
      lastNotifiedAt: json['last_notified_at'] == null
          ? null
          : DateTime.parse(json['last_notified_at'] as String),
    );
  }

  // Подготавливает данные для отправки на сервер при создании нового напоминания.
  Map<String, dynamic> toInsertJson() {
    return {
      'subject_id': subjectId,
      'subject_title': subjectTitle,
      'topic_id': topicId,
      'topic_title': topicTitle,
      'due_at': dueDate.toIso8601String(),
      'source_type': sourceType.value,
      'status': status.value,
      'outcome': outcome.value,
      'max_attempts': maxAttempts,
      'attempts_used': attemptsUsed,
      'last_quiz_percent': lastQuizPercent,
      'repeat_enabled': repeatEnabled,
      'repeat_days': repeatDays,
      'deleted_at': deletedAt?.toIso8601String(),
    };
  }

  // Подготавливает данные для обновления существующего напоминания на сервере.
  Map<String, dynamic> toUpdateJson() {
    return {
      'subject_id': subjectId,
      'subject_title': subjectTitle,
      'topic_id': topicId,
      'topic_title': topicTitle,
      'due_at': dueDate.toIso8601String(),
      'source_type': sourceType.value,
      'status': status.value,
      'outcome': outcome.value,
      'max_attempts': maxAttempts,
      'attempts_used': attemptsUsed,
      'last_quiz_percent': lastQuizPercent,
      'repeat_enabled': repeatEnabled,
      'repeat_days': repeatDays,
      'deleted_at': deletedAt?.toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  static List<int> _parseRepeatDays(Object? raw) {
    if (raw is! List) return const <int>[];
    final days = <int>{};
    for (final item in raw) {
      final value = item is int ? item : int.tryParse(item.toString());
      if (value != null && value >= 0 && value <= 6) {
        days.add(value);
      }
    }
    return days.toList()..sort();
  }
}
