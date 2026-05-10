import 'syllabus_topic_candidate.dart';

// Запись о загруженном файле силлабуса и результатах извлечения тем.
class SyllabusFileRecord {
  const SyllabusFileRecord({
    required this.id,
    required this.subjectId,
    required this.fileName,
    required this.storagePath,
    required this.sizeBytes,
    required this.status,
    required this.isActive,
    required this.createdAt,
    required this.extractedText,
    required this.topics,
    required this.extractionSuccess,
    required this.errorMessage,
  });

  final String id;
  final String subjectId;
  final String fileName;
  final String storagePath;
  final int? sizeBytes;
  final String status;
  final bool isActive;
  final DateTime createdAt;
  final String? extractedText;
  final List<SyllabusTopicCandidate> topics;
  final bool extractionSuccess;
  final String? errorMessage;

  bool get hasExtractedText => (extractedText ?? '').trim().isNotEmpty;
  bool get hasTopics => topics.isNotEmpty;

  // Загружает данные о силлабусе из JSON, включая список извлеченных ИИ тем.
  factory SyllabusFileRecord.fromJson(Map<String, dynamic> json) {
    final rawTopicsSource = json['topics_json'] ?? json['topics'];
    final rawTopics = rawTopicsSource is List<dynamic>
        ? rawTopicsSource
        : const <dynamic>[];
    final createdAtRaw =
        (json['created_at'] as String?) ?? (json['createdAt'] as String?);

    return SyllabusFileRecord(
      id: (json['id'] as String?) ?? (json['record_id'] as String?) ?? '',
      subjectId: (json['subject_id'] as String?) ?? '',
      fileName: (json['file_name'] as String?)?.trim() ?? '',
      storagePath: (json['storage_path'] as String?)?.trim() ?? '',
      sizeBytes: (json['size_bytes'] as num?)?.toInt(),
      status: (json['status'] as String?)?.trim() ?? 'uploaded',
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.tryParse(createdAtRaw ?? '') ?? DateTime.now(),
      extractedText: (json['extracted_text'] as String?)?.trim(),
      topics: rawTopics
          .whereType<Map<String, dynamic>>()
          .map(
            (item) => SyllabusTopicCandidate(
              id: (item['id'] as String?)?.trim(),
              title: (item['title'] as String?)?.trim() ?? '',
              note: (item['note'] as String?)?.trim(),
              sortOrder: (item['sort_order'] as num?)?.toInt(),
              isSelected: item['is_selected'] as bool?,
              isImported: item['is_imported'] as bool?,
            ),
          )
          .where((item) => item.title.isNotEmpty)
          .toList(),
      extractionSuccess: json['extraction_success'] as bool? ?? false,
      errorMessage: (json['error_message'] as String?)?.trim(),
    );
  }
}
