import '../../models/app_language.dart';
import '../api/backend_api_service.dart';

// Сервис для разбора ошибок в тестах. ИИ объясняет, почему выбранный ответ неверен.
class AiQuizReviewService {
  final BackendApiService _api = const BackendApiService();

  Future<String> explainMistake({
    required String subjectTitle,
    required String topicTitle,
    required String questionText,
    required String userAnswer,
    required String correctAnswer,
    required AppLanguage language,
  }) async {
    final decoded = await _api.postJson('/ai/review-mistake', {
      'subject_title': subjectTitle,
      'topic_title': topicTitle,
      'question_text': questionText,
      'user_answer': userAnswer,
      'correct_answer': correctAnswer,
      'language': language.code,
    });

    return (decoded['explanation'] as String?)?.trim() ?? '';
  }
}
