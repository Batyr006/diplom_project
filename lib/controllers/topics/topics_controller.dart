import 'package:flutter/foundation.dart';

import '../../models/topic.dart';
import '../../services/topics/topics_service.dart';

// Контроллер тем (Topics). Управляет списком учебных тем для каждого предмета.
class TopicsController extends ChangeNotifier {
  static const int maxTopicsPerSubject = 4;

  TopicsController({
    TopicsService? service,
    Iterable<Topic> initialTopics = const <Topic>[],
  }) : _service = service ?? TopicsService() {
    _topics.addAll(initialTopics);
  }

  final TopicsService _service;

  final List<Topic> _topics = [];
  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  int topicCountForSubject(String subjectId) {
    return _topics.where((topic) => topic.subjectId == subjectId).length;
  }

  bool hasReachedLimitForSubject(String subjectId) {
    return topicsBySubject(subjectId).length >= maxTopicsPerSubject;
  }

  bool hasDuplicateTitle({
    required String subjectId,
    required String title,
    String? excludingTopicId,
  }) {
    final normalized = _normalizeTitle(title);
    if (normalized.isEmpty) return false;

    return _topics.any((topic) {
      if (topic.subjectId != subjectId) return false;
      if (excludingTopicId != null && topic.id == excludingTopicId) {
        return false;
      }
      return _normalizeTitle(topic.title) == normalized;
    });
  }

  List<Topic> topicsBySubject(String subjectId) {
    return _topics.where((topic) => topic.subjectId == subjectId).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  Topic? getById(String id) {
    try {
      return _topics.firstWhere((topic) => topic.id == id);
    } catch (_) {
      return null;
    }
  }

  void clearState() {
    _topics.clear();
    _isLoading = false;
    _error = null;
    notifyListeners();
  }

  // Загружает список тем (Topics) с бэкенда для указанного предмета (Subject)
  Future<void> loadTopicsForSubject(String subjectId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final loaded = await _service.fetchTopicsBySubject(subjectId);
      _topics.removeWhere((topic) => topic.subjectId == subjectId);
      _topics.addAll(loaded);
    } catch (e) {
      _topics.removeWhere((topic) => topic.subjectId == subjectId);
      _error = 'Не удалось загрузить темы';
      debugPrint('loadTopicsForSubject error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> preloadTopicsForSubjects(List<String> subjectIds) async {
    final uniqueIds = subjectIds.toSet().toList();
    if (uniqueIds.isEmpty) return;

    _error = null;
    for (final subjectId in uniqueIds) {
      try {
        final loaded = await _service.fetchTopicsBySubject(subjectId);
        _topics.removeWhere((topic) => topic.subjectId == subjectId);
        _topics.addAll(loaded);
      } catch (e) {
        debugPrint('preloadTopicsForSubjects error: $e');
      }
    }
    notifyListeners();
  }

  // Создает новую тему (отправляет POST-запрос на сервер) и обновляет список в UI
  // Добавляет новую тему (вручную или через импорт syllabus).
  Future<bool> addTopic({
    required String subjectId,
    required String title,
    String? sourceType,
    String? sourceFileId,
    String? sourceUploadId,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty || hasReachedLimitForSubject(subjectId)) return false;
    if (hasDuplicateTitle(subjectId: subjectId, title: trimmed)) return false;

    try {
      final created = await _service.createTopic(
        subjectId: subjectId,
        title: trimmed,
        sourceType: sourceType ?? 'manual',
        sourceFileId: sourceFileId,
        sourceUploadId: sourceUploadId,
      );
      _topics.add(created);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('addTopic error: $e');
      return false;
    }
  }

  Future<bool> updateTopic({
    required String topicId,
    required String newTitle,
  }) async {
    final trimmed = newTitle.trim();
    if (trimmed.isEmpty) return false;

    final index = _topics.indexWhere((topic) => topic.id == topicId);
    if (index == -1) return false;
    final subjectId = _topics[index].subjectId;
    if (hasDuplicateTitle(
      subjectId: subjectId,
      title: trimmed,
      excludingTopicId: topicId,
    )) {
      return false;
    }

    final old = _topics[index];
    _topics[index] = old.copyWith(title: trimmed);
    notifyListeners();

    try {
      final updated = await _service.updateTopic(
        topicId: topicId,
        newTitle: trimmed,
      );
      _topics[index] = updated;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('updateTopic error: $e');
      _topics[index] = old;
      notifyListeners();
      return false;
    }
  }

  // Удаляет тему локально (чтобы мгновенно пропала из UI) и делает запрос на удаление с сервера
  // Удаляет тему из базы данных и обновляет локальный список.
  Future<void> deleteTopic(String subjectId, String topicId) async {
    final index = _topics.indexWhere((topic) => topic.id == topicId);
    if (index == -1) return;

    final removed = _topics.removeAt(index);
    notifyListeners();

    try {
      await _service.deleteTopic(topicId);
    } catch (e) {
      debugPrint('deleteTopic error: $e');
      _topics.insert(index, removed);
      notifyListeners();
    }
  }

  String _normalizeTitle(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }
}
