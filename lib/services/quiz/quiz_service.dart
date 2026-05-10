import '../../models/app_language.dart';
import '../../models/question.dart';
import '../../models/quiz_difficulty.dart';
import '../api/backend_api_service.dart';

// Сервис для генерации тестов через ИИ.
class QuizService {
  QuizService();

  final BackendApiService _api = const BackendApiService();

  // Запрашивает у сервера генерацию 5 вопросов по выбранной теме.
  Future<List<Question>> generateQuiz({
    required String subjectTitle,
    required String topicTitle,
    required QuizDifficulty difficulty,
    required AppLanguage language,
  }) async {
    final decoded = await _api.postJson('/quiz/generate', {
      'subject_title': subjectTitle,
      'topic_title': topicTitle,
      'difficulty': difficulty.code,
      'language': language.code,
    }, requestTimeout: const Duration(seconds: 50));

    final rawQuestions =
        decoded['questions'] as List<dynamic>? ?? const <dynamic>[];

    final questions = rawQuestions
        .whereType<Map<String, dynamic>>()
        .map(Question.fromJson)
        .where((question) => question.text.trim().isNotEmpty)
        .toList();

    if (questions.length != 5) {
      throw const FormatException('AI must return exactly 5 questions');
    }

    return questions;
  }
}
