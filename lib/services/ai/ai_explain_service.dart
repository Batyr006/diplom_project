import '../../models/app_language.dart';
import '../api/backend_api_service.dart';

// Сервис для получения объяснений учебных тем от ИИ (генерация контента).
class AiExplainService {
  final BackendApiService _api = const BackendApiService();

  Future<String> explainTopic({
    required String subjectTitle,
    required String topicTitle,
    required AppLanguage language,
  }) async {
    final decoded = await _api.postJson('/ai/explain-topic', {
      'subject_title': subjectTitle,
      'topic_title': topicTitle,
      'language': language.code,
    });

    return (decoded['explanation'] as String?)?.trim() ?? '';
  }
}
