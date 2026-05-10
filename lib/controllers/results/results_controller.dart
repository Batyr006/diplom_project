import 'package:flutter/foundation.dart';

import '../../models/quiz_attempt_record.dart';
import '../../services/results/results_service.dart';

// Контроллер результатов. Хранит историю попыток прохождения квизов и аналитику.
class ResultsController extends ChangeNotifier {
  ResultsController({
    ResultsService? service,
    bool autoLoad = true,
    Iterable<QuizAttemptRecord> initialAttempts = const <QuizAttemptRecord>[],
  }) : _service = service ?? ResultsService() {
    _attempts = List<QuizAttemptRecord>.from(initialAttempts);
    if (autoLoad) {
      loadResults();
    }
  }

  final ResultsService _service;

  bool _isLoading = false;
  String? _error;
  List<QuizAttemptRecord> _attempts = [];

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<QuizAttemptRecord> get attempts => List.unmodifiable(_attempts);

  List<String> get subjectTitles {
    final items =
        _attempts
            .map((attempt) => attempt.subjectTitle.trim())
            .where((title) => title.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return List.unmodifiable(items);
  }

  void clearState() {
    _attempts = [];
    _isLoading = false;
    _error = null;
    notifyListeners();
  }

  // Загружает историю прохождения квизов для текущего пользователя.
  Future<void> loadResults() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _attempts = await _service.fetchQuizAttempts();
    } catch (e) {
      _attempts = [];
      _error = 'Не удалось загрузить результаты';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
