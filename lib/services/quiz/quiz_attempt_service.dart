import '../../models/question.dart';
import '../../models/quiz_difficulty.dart';
import '../api/backend_api_service.dart';
import '../auth/auth_session_store.dart';

// Сервис для сохранения результатов прохождения тестов.
class QuizAttemptService {
  final BackendApiService _api = const BackendApiService();

  // Отправляет результаты теста (количество правильных ответов и сами ответы) на сервер.
  Future<String> saveAttempt({
    required String subjectId,
    required String topicId,
    required QuizDifficulty difficulty,
    required List<Question> questions,
    required List<int?> selectedAnswers,
    required int correctAnswers,
  }) async {
    if (!AuthSessionStore.instance.isAuthenticated) {
      throw Exception('User is not authenticated');
    }

    final answers = <Map<String, dynamic>>[];
    for (var index = 0; index < questions.length; index++) {
      final question = questions[index];
      final selectedIndex =
          index < selectedAnswers.length ? selectedAnswers[index] : null;

      answers.add({
        'question_order': index + 1,
        'question_text': question.text,
        'options': question.options,
        'selected_index': selectedIndex,
        'correct_index': question.correctIndex,
      });
    }

    final decoded = await _api.postJson('/quiz/submit', {
      'subject_id': subjectId,
      'topic_id': topicId,
      'difficulty': difficulty.code,
      'correct_answers': correctAnswers,
      'answers': answers,
    });

    final attemptId = (decoded['attempt_id'] as String?)?.trim();
    if (attemptId == null || attemptId.isEmpty) {
      throw const FormatException('Backend did not return a valid attempt_id.');
    }

    return attemptId;
  }
}
