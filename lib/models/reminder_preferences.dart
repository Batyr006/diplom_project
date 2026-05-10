// Настройки напоминаний пользователя (время обзора, интервалы повторений).
class ReminderPreferences {
  final String defaultReviewTime;
  final int defaultManualDays;
  final int defaultAfterFailedDays;
  final int defaultAfterPassedDays;
  final int defaultMaxAttempts;

  const ReminderPreferences({
    required this.defaultReviewTime,
    required this.defaultManualDays,
    required this.defaultAfterFailedDays,
    required this.defaultAfterPassedDays,
    required this.defaultMaxAttempts,
  });

  const ReminderPreferences.defaults()
    : defaultReviewTime = '18:00',
      defaultManualDays = 1,
      defaultAfterFailedDays = 1,
      defaultAfterPassedDays = 5,
      defaultMaxAttempts = 5;

  factory ReminderPreferences.fromJson(Map<String, dynamic> json) {
    return ReminderPreferences(
      defaultReviewTime:
          (json['default_review_time'] as String?)?.trim().isNotEmpty == true
          ? (json['default_review_time'] as String).trim()
          : '18:00',
      defaultManualDays: _positiveInt(json['default_manual_days'], 1),
      defaultAfterFailedDays: _positiveInt(
        json['default_after_failed_days'],
        1,
      ),
      defaultAfterPassedDays: _positiveInt(
        json['default_after_passed_days'],
        5,
      ),
      defaultMaxAttempts: _positiveInt(json['default_max_attempts'], 5),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'default_review_time': defaultReviewTime,
      'default_manual_days': defaultManualDays,
      'default_after_failed_days': defaultAfterFailedDays,
      'default_after_passed_days': defaultAfterPassedDays,
      'default_max_attempts': defaultMaxAttempts,
    };
  }

  int get reviewHour => _timePart(0, 18);
  int get reviewMinute => _timePart(1, 0);

  int _timePart(int index, int fallback) {
    final parts = defaultReviewTime.split(':');
    if (parts.length < 2) return fallback;
    final value = int.tryParse(parts[index]);
    if (value == null) return fallback;
    if (index == 0 && value >= 0 && value <= 23) return value;
    if (index == 1 && value >= 0 && value <= 59) return value;
    return fallback;
  }

  static int _positiveInt(Object? raw, int fallback) {
    final value = raw is int ? raw : int.tryParse(raw?.toString() ?? '');
    if (value == null || value <= 0) return fallback;
    return value;
  }
}
