import 'package:flutter/foundation.dart';

import 'quiz_difficulty.dart';

// Модель записи о попытке прохождения теста (история результатов).
@immutable
class QuizAttemptRecord {
  final String id;
  final String subjectId;
  final String subjectTitle;
  final String topicId;
  final String topicTitle;
  final QuizDifficulty difficulty;
  final int totalQuestions;
  final int correctAnswers;
  final int percent;
  final DateTime createdAt;

  const QuizAttemptRecord({
    required this.id,
    required this.subjectId,
    required this.subjectTitle,
    required this.topicId,
    required this.topicTitle,
    required this.difficulty,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.percent,
    required this.createdAt,
  });

  factory QuizAttemptRecord.fromJson(Map<String, dynamic> json) {
    final subjectMap = json['subjects'] is Map
        ? Map<String, dynamic>.from(json['subjects'] as Map)
        : null;
    final topicMap = json['topics'] is Map
        ? Map<String, dynamic>.from(json['topics'] as Map)
        : null;

    return QuizAttemptRecord(
      id: json['id'] as String,
      subjectId: json['subject_id'] as String,
      subjectTitle: subjectMap != null
          ? (subjectMap['title'] as String? ?? '')
          : '',
      topicId: json['topic_id'] as String,
      topicTitle: topicMap != null
          ? (topicMap['title'] as String? ?? '')
          : '',
      difficulty: quizDifficultyFromCode(json['difficulty'] as String?),
      totalQuestions: json['total_questions'] as int? ?? 0,
      correctAnswers: json['correct_answers'] as int? ?? 0,
      percent: json['percent'] as int? ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
