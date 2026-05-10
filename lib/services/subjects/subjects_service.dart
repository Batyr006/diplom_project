import '../../models/subject.dart';
import '../api/backend_api_service.dart';
import '../auth/auth_session_store.dart';

// Сервис для управления списком учебных предметов.
class SubjectsService {
  SubjectsService();

  final BackendApiService _api = const BackendApiService();

  // Получает список всех предметов текущего пользователя.
  Future<List<Subject>> fetchSubjects() async {
    if (!AuthSessionStore.instance.isAuthenticated) {
      return [];
    }

    final data = await _api.getJsonList('/subjects');
    return data
        .whereType<Map<String, dynamic>>()
        .map(Subject.fromJson)
        .toList();
  }

  Future<Subject> createSubject(String title) async {
    if (!AuthSessionStore.instance.isAuthenticated) {
      throw Exception('User is not authenticated');
    }

    final response = await _api.postJson('/subjects', {'title': title.trim()});

    return Subject.fromJson(response);
  }

  Future<Subject> updateSubject({
    required String id,
    required String title,
  }) async {
    if (!AuthSessionStore.instance.isAuthenticated) {
      throw Exception('User is not authenticated');
    }

    final response = await _api.patchJson('/subjects/$id', {'title': title.trim()});

    return Subject.fromJson(response);
  }

  Future<void> deleteSubject(String id) async {
    if (!AuthSessionStore.instance.isAuthenticated) {
      throw Exception('User is not authenticated');
    }

    await _api.deleteJson('/subjects/$id');
  }
}
