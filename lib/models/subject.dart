import 'package:flutter/foundation.dart';

// Модель учебного предмета.
@immutable
class Subject {
  final String id;
  final String title;
  final DateTime createdAt;

  const Subject({
    required this.id,
    required this.title,
    required this.createdAt,
  });

  Subject copyWith({
    String? title,
  }) {
    return Subject(
      id: id,
      title: title ?? this.title,
      createdAt: createdAt,
    );
  }

  // На будущее — удобно будет маппить из БД (Supabase)
  factory Subject.fromJson(Map<String, dynamic> json) {
    return Subject(
      id: json['id'] as String,
      title: json['title'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'created_at': createdAt.toIso8601String(),
    };
  }
}