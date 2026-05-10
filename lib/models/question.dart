import 'package:flutter/foundation.dart';

// Модель одного вопроса в квизе: текст вопроса, варианты ответов и индекс правильного.
@immutable
class Question {
  final String id;
  final String text;
  final List<String> options;
  final int correctIndex;

  const Question({
    required this.id,
    required this.text,
    required this.options,
    required this.correctIndex,
  });

  // Парсинг вопроса из JSON. Проверяет наличие 4 вариантов ответов и корректный индекс.
  factory Question.fromJson(Map<String, dynamic> json) {
    final options = (json['options'] as List<dynamic>? ?? const <dynamic>[])
        .map((item) => _sanitizeQuizText(item.toString()))
        .where((item) => item.isNotEmpty)
        .toList();

    final correctIndex = json['correct_index'] as int? ?? -1;
    final text = _sanitizeQuizText(json['text'] as String? ?? '');
    if (options.length != 4) {
      throw const FormatException('Question must contain exactly 4 options');
    }
    if (text.isEmpty) {
      throw const FormatException('Question text must not be empty');
    }
    if (correctIndex < 0 || correctIndex >= options.length) {
      throw const FormatException('Question has invalid correct_index');
    }

    return Question(
      id: (json['id'] as String?)?.trim().isNotEmpty == true
          ? (json['id'] as String).trim()
          : UniqueKey().toString(),
      text: text,
      options: options,
      correctIndex: correctIndex,
    );
  }
}

String _sanitizeQuizText(String value) {
  return value.replaceAll(RegExp(r'[\u200B-\u200D\uFEFF]'), '').trim();
}
