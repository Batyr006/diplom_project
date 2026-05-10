import '../../models/app_language.dart';
import '../../models/syllabus_topic_candidate.dart';
import '../api/backend_api_service.dart';

// Сервис для извлечения учебных тем из текста силлабуса (парсинг документа через ИИ).
class AiSyllabusService {
  final BackendApiService _api = const BackendApiService();

  Future<List<SyllabusTopicCandidate>> extractTopics({
    required String subjectTitle,
    required String syllabusText,
    required AppLanguage language,
    String? recordId,
  }) async {
    final decoded = await _api.postJson('/syllabus/extract-topics', {
      'subject_title': subjectTitle,
      'syllabus_text': syllabusText,
      'language': language.code,
      if (recordId != null && recordId.trim().isNotEmpty) 'record_id': recordId,
    });
    final rawTopics = decoded['topics'] as List<dynamic>? ?? const <dynamic>[];

    final results = <SyllabusTopicCandidate>[];
    for (final item in rawTopics) {
      if (item is! Map<String, dynamic>) continue;

      final title = (item['title'] as String?)?.trim() ?? '';
      final note = (item['note'] as String?)?.trim();
      if (title.isEmpty) continue;

      final duplicate = results.any(
        (existing) => existing.title.toLowerCase() == title.toLowerCase(),
      );
      if (duplicate) continue;

      results.add(
        SyllabusTopicCandidate(
          title: title,
          note: note?.isEmpty == true ? null : note,
        ),
      );
    }

    return results;
  }
}
