import '../../models/topic.dart';
import '../api/backend_api_service.dart';
import '../auth/auth_session_store.dart';

// Сервис для управления учебными темами внутри предметов.
class TopicsService {
  TopicsService();

  final BackendApiService _api = const BackendApiService();

  // Загружает все темы для конкретного предмета.
  Future<List<Topic>> fetchTopicsBySubject(String subjectId) async {
    if (!AuthSessionStore.instance.isAuthenticated) {
      return [];
    }

    final data = await _api.getJsonList('/topics?subject_id=$subjectId');
    return data
        .whereType<Map<String, dynamic>>()
        .map(Topic.fromJson)
        .toList();
  }

  Future<Topic> createTopic({
    required String subjectId,
    required String title,
    String sourceType = 'manual',
    String? sourceFileId,
    String? sourceUploadId,
  }) async {
    if (!AuthSessionStore.instance.isAuthenticated) {
      throw Exception('User is not authenticated');
    }

    final syllabusReferenceId = (sourceFileId ?? sourceUploadId)?.trim() ?? '';
    final normalizedSourceFileId = sourceType == 'syllabus'
        ? (syllabusReferenceId.isNotEmpty ? syllabusReferenceId : null)
        : sourceFileId;

    final response = await _api.postJson('/topics', {
      'subject_id': subjectId,
      'title': title.trim(),
      'source_type': sourceType,
      'source_file_id': normalizedSourceFileId,
      'source_upload_id': sourceType == 'syllabus' ? null : sourceUploadId,
    });

    return Topic.fromJson(response);
  }

  Future<Topic> updateTopic({
    required String topicId,
    required String newTitle,
  }) async {
    if (!AuthSessionStore.instance.isAuthenticated) {
      throw Exception('User is not authenticated');
    }

    final response = await _api.patchJson('/topics/$topicId', {'title': newTitle.trim()});

    return Topic.fromJson(response);
  }

  Future<void> deleteTopic(String topicId) async {
    if (!AuthSessionStore.instance.isAuthenticated) {
      throw Exception('User is not authenticated');
    }

    await _api.deleteJson('/topics/$topicId');
  }
}
