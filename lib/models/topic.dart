import 'package:flutter/foundation.dart';

// Модель учебной темы.
@immutable
class Topic {
  final String id;
  final String subjectId;
  final String title;
  final DateTime createdAt;

  const Topic({
    required this.id,
    required this.subjectId,
    required this.title,
    required this.createdAt,
  });

  Topic copyWith({
    String? title,
  }) {
    return Topic(
      id: id,
      subjectId: subjectId,
      title: title ?? this.title,
      createdAt: createdAt,
    );
  }

  factory Topic.fromJson(Map<String, dynamic> json) {
    return Topic(
      id: json['id'] as String,
      subjectId: json['subject_id'] as String,
      title: json['title'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'subject_id': subjectId,
      'title': title,
      'created_at': createdAt.toIso8601String(),
    };
  }
}