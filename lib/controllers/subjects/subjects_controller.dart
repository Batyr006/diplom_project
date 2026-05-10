import 'package:flutter/foundation.dart';

import '../../models/subject.dart';
import '../../services/subjects/subjects_service.dart';

// Контроллер для управления списком предметов (Subjects).
// Хранит данные в памяти и связывается с бэкендом (SubjectsService).
// Контроллер предметов (Subjects). Загружает список учебных дисциплин пользователя.
class SubjectsController extends ChangeNotifier {
  static const int maxSubjects = 3;

  SubjectsController({
    SubjectsService? service,
    bool autoLoad = true,
    Iterable<Subject> initialSubjects = const <Subject>[],
  }) : _service = service ?? SubjectsService() {
    _subjects.addAll(initialSubjects);
    if (autoLoad) {
      loadSubjects();
    }
  }

  final SubjectsService _service;

  final List<Subject> _subjects = [];
  bool _isLoading = false;
  String? _error;

  List<Subject> get subjects => List.unmodifiable(_subjects);
  bool get isLoading => _isLoading;
  String? get error => _error;

  int get totalSubjects => _subjects.length;
  bool get hasReachedLimit => totalSubjects >= maxSubjects;

  bool hasDuplicateTitle(String title, {String? excludingSubjectId}) {
    final normalized = _normalizeTitle(title);
    if (normalized.isEmpty) return false;

    return _subjects.any((subject) {
      if (excludingSubjectId != null && subject.id == excludingSubjectId) {
        return false;
      }
      return _normalizeTitle(subject.title) == normalized;
    });
  }

  Subject? getById(String id) {
    try {
      return _subjects.firstWhere((subject) => subject.id == id);
    } catch (_) {
      return null;
    }
  }

  void clearState() {
    _subjects.clear();
    _isLoading = false;
    _error = null;
    notifyListeners();
  }

  // Загружает список предметов с сервера и обновляет UI
  Future<void> loadSubjects() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final loaded = await _service.fetchSubjects();
      _subjects
        ..clear()
        ..addAll(loaded);
    } catch (e) {
      _subjects.clear();
      _error = 'Не удалось загрузить предметы';
      debugPrint('loadSubjects error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Создает новый предмет (отправляет на бэкенд) и добавляет его в начало списка
  Future<bool> addSubject(String title) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty || hasReachedLimit) return false;
    if (hasDuplicateTitle(trimmed)) return false;

    try {
      final created = await _service.createSubject(trimmed);
      _subjects.insert(0, created);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('addSubject error: $e');
      return false;
    }
  }

  // Изменяет название существующего предмета
  Future<bool> updateSubject(String id, String newTitle) async {
    final trimmed = newTitle.trim();
    if (trimmed.isEmpty) return false;

    final index = _subjects.indexWhere((subject) => subject.id == id);
    if (index == -1) return false;
    if (hasDuplicateTitle(trimmed, excludingSubjectId: id)) return false;

    final old = _subjects[index];
    _subjects[index] = old.copyWith(title: trimmed);
    notifyListeners();

    try {
      final updated = await _service.updateSubject(id: id, title: trimmed);
      _subjects[index] = updated;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('updateSubject error: $e');
      _subjects[index] = old;
      notifyListeners();
      return false;
    }
  }

  // Удаляет предмет локально и отправляет запрос на удаление на сервер
  Future<void> deleteSubject(String id) async {
    final index = _subjects.indexWhere((subject) => subject.id == id);
    if (index == -1) return;

    final removed = _subjects.removeAt(index);
    notifyListeners();

    try {
      await _service.deleteSubject(id);
    } catch (e) {
      debugPrint('deleteSubject error: $e');
      _subjects.insert(index, removed);
      notifyListeners();
    }
  }

  String _normalizeTitle(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }
}
