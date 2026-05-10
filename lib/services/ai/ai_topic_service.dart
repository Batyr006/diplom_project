import '../../models/app_language.dart';
import '../../models/topic_validation_result.dart';
import '../api/backend_api_service.dart';

// Сервис для проверки корректности темы (чтобы тема соответствовала предмету).
class AiTopicService {
  final BackendApiService _api = const BackendApiService();

  // Проверяет название темы через ИИ на соответствие предмету и отсутствие спама.
  Future<TopicValidationResult> validateTopic({
    required String subjectTitle,
    required String topicTitle,
    required AppLanguage language,
  }) async {
    final attemptedTitle = topicTitle.trim();

    try {
      final decoded = await _api.postJson('/ai/validate-topic', {
        'subject_title': subjectTitle,
        'topic_title': attemptedTitle,
        'language': language.code,
      });

      final decision = _parseDecision(decoded['decision']?.toString());
      final normalizedTitle =
          (decoded['normalized_title'] as String?)?.trim().isNotEmpty == true
          ? (decoded['normalized_title'] as String).trim()
          : attemptedTitle;
      final reason = (decoded['reason'] as String?)?.trim();
      final rawSuggestions =
          (decoded['suggestions'] as List<dynamic>? ?? const <dynamic>[])
              .map((item) => item.toString().trim())
              .where((item) => item.isNotEmpty)
              .toList();

      final suggestions = <String>[];
      for (final suggestion in rawSuggestions) {
        final duplicate = suggestions.any(
          (existing) => existing.toLowerCase() == suggestion.toLowerCase(),
        );
        if (!duplicate) {
          suggestions.add(suggestion);
        }
        if (suggestions.length == 3) break;
      }

      return TopicValidationResult(
        decision: decision,
        normalizedTitle: normalizedTitle,
        reason: reason,
        suggestions: suggestions,
      );
    } catch (_) {
      // Keep manual topic creation working even when the AI validator is down.
      return TopicValidationResult(
        decision: TopicValidationDecision.valid,
        normalizedTitle: attemptedTitle,
      );
    }
  }

  TopicValidationDecision _parseDecision(String? rawDecision) {
    switch (rawDecision?.trim().toLowerCase()) {
      case 'valid':
        return TopicValidationDecision.valid;
      case 'suggest':
        return TopicValidationDecision.suggest;
      default:
        return TopicValidationDecision.invalid;
    }
  }
}
