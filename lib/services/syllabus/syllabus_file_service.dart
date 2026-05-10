import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/app_language.dart';
import '../../models/syllabus_file_record.dart';
import '../api/backend_api_service.dart';
import '../auth/auth_session_store.dart';

// Сервис для работы с файлами силлабусов (загрузка, парсинг, удаление).
class SyllabusFileService {
  static const int maxFileSizeBytes = 10 * 1024 * 1024;
  static const Set<String> allowedExtensions = {
    'pdf',
    'docx',
    'txt',
    'md',
    'rtf',
  };

  final BackendApiService _api = const BackendApiService();

  Future<List<SyllabusFileRecord>> fetchFilesBySubject(String subjectId) async {
    final data = await _api.getJsonList('/syllabus/subject/$subjectId');
    return data
        .whereType<Map<String, dynamic>>()
        .map(SyllabusFileRecord.fromJson)
        .toList();
  }

  Future<List<SyllabusFileRecord>> fetchAllFiles() async {
    final data = await _api.getJsonList('/syllabus/all');
    return data
        .whereType<Map<String, dynamic>>()
        .map(SyllabusFileRecord.fromJson)
        .toList();
  }

  Future<SyllabusFileRecord?> fetchLatestActiveBySubject(String subjectId) async {
    final files = await fetchFilesBySubject(subjectId);
    for (final file in files) {
      if (file.isActive) {
        return file;
      }
    }
    return files.isEmpty ? null : files.first;
  }

  // Загружает файл на сервер и запускает процесс извлечения тем через ИИ.
  Future<SyllabusFileRecord> uploadAndProcessSyllabus({
    required String subjectId,
    required String subjectTitle,
    required String fileName,
    required List<int> fileBytes,
    required AppLanguage language,
  }) async {
    final accessToken = AuthSessionStore.instance.accessToken;
    if (accessToken == null || accessToken.trim().isEmpty) {
      throw Exception('User is not authenticated');
    }

    final normalizedFileName = fileName.trim();
    final sizeBytes = fileBytes.length;
    final extension = _fileExtension(normalizedFileName);

    if (!allowedExtensions.contains(extension)) {
      throw Exception(
        'Unsupported file format. Allowed: PDF, DOCX, TXT, MD, RTF.',
      );
    }

    if (sizeBytes > maxFileSizeBytes) {
      throw Exception(
        'File is too large. Maximum size is ${_formatMegabytes(maxFileSizeBytes)} MB.',
      );
    }

    try {
      final uri = _api.buildUri('/syllabus/process');
      final request = http.MultipartRequest('POST', uri)
        ..fields['subject_title'] = subjectTitle
        ..fields['subject_id'] = subjectId
        ..headers['Authorization'] = 'Bearer ${accessToken.trim()}'
        ..fields['language'] = language.code
        ..files.add(
          http.MultipartFile.fromBytes(
            'file',
            fileBytes,
            filename: normalizedFileName,
          ),
        );

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode >= 400) {
        throw Exception(_extractBackendError(response.body));
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      return _mapBackendProcessResponse(
        decoded,
        fallbackSubjectId: subjectId,
      );
    } catch (e) {
      throw Exception('Syllabus backend error: $e');
    }
  }

  Future<void> deleteSyllabus({
    required SyllabusFileRecord file,
    required bool deleteImportedTopics,
  }) async {
    await _api.deleteJson(
      '/syllabus/${file.id}?delete_imported_topics=$deleteImportedTopics',
    );
  }

  SyllabusFileRecord _mapBackendProcessResponse(
    Map<String, dynamic> json, {
    required String fallbackSubjectId,
  }) {
    final normalized = Map<String, dynamic>.from(json);
    normalized['id'] = (json['record_id'] as String?)?.trim() ?? '';
    normalized['subject_id'] =
        (json['subject_id'] as String?)?.trim() ?? fallbackSubjectId;
    normalized['topics_json'] = json['topics'];
    return SyllabusFileRecord.fromJson(normalized);
  }

  String _extractBackendError(String rawBody) {
    try {
      final decoded = jsonDecode(rawBody) as Map<String, dynamic>;
      final detail = decoded['detail'];
      if (detail is String && detail.trim().isNotEmpty) {
        return detail.trim();
      }
    } catch (_) {
      // Fall through to the raw body.
    }

    return rawBody;
  }

  String _fileExtension(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex == -1 || dotIndex == fileName.length - 1) {
      return '';
    }
    return fileName.substring(dotIndex + 1).trim().toLowerCase();
  }

  String _formatMegabytes(int bytes) {
    return (bytes / (1024 * 1024)).toStringAsFixed(0);
  }
}
