import '../../models/app_language.dart';
import '../../models/topic_validation_result.dart';
import '../api/backend_api_service.dart';

// Сервис для валидации названий предметов через ИИ.
class AiSubjectService {
  final BackendApiService _api = const BackendApiService();

  Future<TopicValidationResult> validateSubjectTitle(
    String input, {
    required AppLanguage language,
  }) async {
    final attemptedTitle = input.trim();

    try {
      final decoded = await _api.postJson('/ai/validate-subject', {
        'input': attemptedTitle,
        'language': language.code,
      });

      final decision = _parseDecision(decoded['decision']?.toString());
      final normalizedTitle =
          (decoded['normalized_title'] as String?)?.trim().isNotEmpty == true
          ? (decoded['normalized_title'] as String).trim()
          : attemptedTitle;
      final reason = (decoded['reason'] as String?)?.trim();
      final suggestions =
          (decoded['suggestions'] as List<dynamic>? ?? const <dynamic>[])
              .map((item) => item.toString().trim())
              .where((item) => item.isNotEmpty)
              .toSet()
              .take(3)
              .toList();

      return TopicValidationResult(
        decision: decision,
        normalizedTitle: normalizedTitle,
        reason: reason,
        suggestions: suggestions,
      );
    } catch (_) {
      // Do not block subject creation when AI validation is temporarily unavailable.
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
