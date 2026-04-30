import 'package:flutter/foundation.dart';

@immutable
class SyllabusTopicCandidate {
  final String title;
  final String? note;
  final String? id;
  final int? sortOrder;
  final bool? isSelected;
  final bool? isImported;

  const SyllabusTopicCandidate({
    required this.title,
    this.note,
    this.id,
    this.sortOrder,
    this.isSelected,
    this.isImported,
  });
}
