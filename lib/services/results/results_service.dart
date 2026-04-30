import '../../models/quiz_attempt_record.dart';
import '../api/backend_api_service.dart';
import '../auth/auth_session_store.dart';

class ResultsService {
  final BackendApiService _api = const BackendApiService();

  Future<List<QuizAttemptRecord>> fetchQuizAttempts() async {
    if (!AuthSessionStore.instance.isAuthenticated) {
      return [];
    }

    final data = await _api.getJsonList('/results');
    return data
        .whereType<Map<String, dynamic>>()
        .map(QuizAttemptRecord.fromJson)
        .toList();
  }
}
