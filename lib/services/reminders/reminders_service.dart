import '../../models/reminder_item.dart';
import '../../models/reminder_preferences.dart';
import '../api/backend_api_service.dart';
import '../auth/auth_session_store.dart';

// Сервис для управления напоминаниями (интервальные повторения).
class RemindersService {
  final BackendApiService _api = const BackendApiService();

  Future<ReminderPreferences> fetchPreferences() async {
    if (!AuthSessionStore.instance.isAuthenticated) {
      return const ReminderPreferences.defaults();
    }

    final data = await _api.getJson('/reminders/preferences');
    return ReminderPreferences.fromJson(data);
  }

  Future<ReminderPreferences> updatePreferences(
    ReminderPreferences preferences,
  ) async {
    if (!AuthSessionStore.instance.isAuthenticated) {
      throw Exception('User is not authenticated');
    }

    final data = await _api.patchJson(
      '/reminders/preferences',
      preferences.toJson(),
    );
    return ReminderPreferences.fromJson(data);
  }

  // Получает список всех активных напоминаний пользователя.
  Future<List<ReminderItem>> fetchReminders() async {
    if (!AuthSessionStore.instance.isAuthenticated) {
      return [];
    }

    final data = await _api.getJsonList('/reminders');
    return data
        .whereType<Map<String, dynamic>>()
        .map(ReminderItem.fromJson)
        .toList();
  }

  // Создает новое напоминание (вручную или автоматически после теста).
  Future<ReminderItem> createReminder(ReminderItem reminder) async {
    if (!AuthSessionStore.instance.isAuthenticated) {
      throw Exception('User is not authenticated');
    }

    final response = await _api.postJson('/reminders', reminder.toInsertJson());

    return ReminderItem.fromJson(response);
  }

  Future<ReminderItem> updateReminder(ReminderItem reminder) async {
    if (!AuthSessionStore.instance.isAuthenticated) {
      throw Exception('User is not authenticated');
    }

    final response = await _api.patchJson(
      '/reminders/${reminder.id}',
      reminder.toUpdateJson(),
    );

    return ReminderItem.fromJson(response);
  }
}
