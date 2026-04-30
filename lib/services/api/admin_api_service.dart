import 'backend_api_service.dart';

class AdminApiService {
  const AdminApiService();

  final BackendApiService _api = const BackendApiService();

  Future<List<dynamic>> getUsers() async {
    return _api.getJsonList('/admin/users');
  }

  Future<Map<String, dynamic>> getUserStats(String userId) async {
    return _api.getJson('/admin/users/$userId/stats');
  }

  Future<void> updateUserRole(String userId, String newRole) async {
    await _api.patchJson('/admin/users/$userId/role', {'role': newRole});
  }
}
