import 'backend_api_service.dart';

// Сервис для административных действий: управление пользователями и их статистикой.
class AdminApiService {
  const AdminApiService();

  final BackendApiService _api = const BackendApiService();

  // Получает список всех зарегистрированных пользователей системы.
  Future<List<dynamic>> getUsers() async {
    return _api.getJsonList('/admin/users');
  }

  // Получает детальную статистику конкретного пользователя по его ID.
  Future<Map<String, dynamic>> getUserStats(String userId) async {
    return _api.getJson('/admin/users/$userId/stats');
  }

  // Изменяет роль пользователя (например, назначает администратором).
  Future<void> updateUserRole(String userId, String newRole) async {
    await _api.patchJson('/admin/users/$userId/role', {'role': newRole});
  }
}
