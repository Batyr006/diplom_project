import 'package:flutter/foundation.dart';

enum TopicValidationDecision {
  valid,
  suggest,
  invalid,
}

// Результат валидации названия темы или предмета через ИИ.
@immutable
class TopicValidationResult {
  final TopicValidationDecision decision;
  final String normalizedTitle;
  final String? reason;
  final List<String> suggestions;

  const TopicValidationResult({
    required this.decision,
    required this.normalizedTitle,
    this.reason,
    this.suggestions = const [],
  });

  bool get isValid => decision == TopicValidationDecision.valid;
  bool get requiresSuggestionChoice =>
      decision == TopicValidationDecision.suggest;

  factory TopicValidationResult.failure({
    required String attemptedTitle,
    required String reason,
  }) {
    return TopicValidationResult(
      decision: TopicValidationDecision.invalid,
      normalizedTitle: attemptedTitle.trim(),
      reason: reason,
    );
  }
}
