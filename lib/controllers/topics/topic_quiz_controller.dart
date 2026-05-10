import 'package:flutter/foundation.dart';

import '../../models/app_language.dart';
import '../../models/question.dart';
import '../../models/quiz_difficulty.dart';
import '../../models/quiz_mistake.dart';
import '../../services/quiz/quiz_service.dart';

// Контроллер для проведения теста (квиза) по теме. Управляет вопросами и подсчетом баллов.
class TopicQuizController extends ChangeNotifier {
  final QuizService _service;

  TopicQuizController({QuizService? service})
    : _service = service ?? QuizService();

  bool _isLoading = false;
  String? _error;
  List<Question> _questions = [];
  List<int?> _selectedAnswers = [];
  int _currentIndex = 0;
  int? _selectedIndex;
  int _correctAnswers = 0;
  bool _isFinished = false;
  bool _postQuizHandled = false;
  QuizDifficulty _difficulty = QuizDifficulty.normal;

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Question> get questions => _questions;
  List<int?> get selectedAnswers => List.unmodifiable(_selectedAnswers);
  int get currentIndex => _currentIndex;
  int? get selectedIndex => _selectedIndex;
  int get correctAnswers => _correctAnswers;
  bool get isFinished => _isFinished;
  bool get needsPostQuizActions => _isFinished && !_postQuizHandled;
  QuizDifficulty get difficulty => _difficulty;
  // Геттер для получения списка всех ошибок, допущенных пользователем в тесте.
  List<QuizMistake> get mistakes {
    final items = <QuizMistake>[];

    for (var index = 0; index < _questions.length; index++) {
      final selected = index < _selectedAnswers.length
          ? _selectedAnswers[index]
          : null;
      if (selected == null || selected == _questions[index].correctIndex) {
        continue;
      }

      items.add(
        QuizMistake(
          questionNumber: index + 1,
          question: _questions[index],
          selectedIndex: selected,
        ),
      );
    }

    return items;
  }

  Question? get currentQuestion {
    if (_questions.isEmpty || _currentIndex >= _questions.length) return null;
    return _questions[_currentIndex];
  }

  int get totalQuestions => _questions.length;

  double get progress {
    if (_questions.isEmpty) return 0;
    return (_currentIndex + 1) / _questions.length;
  }

  int get percent {
    if (_questions.isEmpty) return 0;
    return ((_correctAnswers / _questions.length) * 100).round();
  }

  // Начинает новый тест: сбрасывает состояние и загружает вопросы с сервера через ИИ.
  Future<void> startQuiz({
    required String subjectTitle,
    required String topicTitle,
    required AppLanguage language,
    QuizDifficulty difficulty = QuizDifficulty.normal,
  }) async {
    _isLoading = true;
    _error = null;
    _questions = [];
    _selectedAnswers = [];
    _currentIndex = 0;
    _selectedIndex = null;
    _correctAnswers = 0;
    _isFinished = false;
    _postQuizHandled = false;
    _difficulty = difficulty;
    notifyListeners();

    try {
      final data = await _service.generateQuiz(
        subjectTitle: subjectTitle,
        topicTitle: topicTitle,
        difficulty: difficulty,
        language: language,
      );

      _questions = data;
      _selectedAnswers = List<int?>.filled(_questions.length, null);
    } catch (error) {
      final raw = error.toString().replaceFirst('Exception: ', '').trim();
      _error = raw.isNotEmpty
          ? raw
          : language.pick(
              russian: 'Не удалось загрузить тест',
              kazakh: 'Тестті жүктеу мүмкін болмады',
              english: 'Could not load the quiz',
            );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Выбор варианта ответа пользователем (подсветка выбранного индекса).
  void selectAnswer(int index) {
    if (_isFinished) return;
    _selectedIndex = index;
    notifyListeners();
  }

  // Переход к следующему вопросу. Проверяет правильность текущего и обновляет счетчик.
  void nextQuestion() {
    if (_selectedIndex == null || currentQuestion == null) return;

    _selectedAnswers[_currentIndex] = _selectedIndex;
    final isCorrect = _selectedIndex == currentQuestion!.correctIndex;
    if (isCorrect) {
      _correctAnswers += 1;
    }

    if (_currentIndex >= _questions.length - 1) {
      _isFinished = true;
    } else {
      _currentIndex += 1;
      _selectedIndex = null;
    }

    notifyListeners();
  }

  Future<void> restartQuiz({
    required String subjectTitle,
    required String topicTitle,
    required AppLanguage language,
    QuizDifficulty? difficulty,
  }) async {
    await startQuiz(
      subjectTitle: subjectTitle,
      topicTitle: topicTitle,
      language: language,
      difficulty: difficulty ?? _difficulty,
    );
  }

  void markPostQuizHandled() {
    if (_postQuizHandled) return;
    _postQuizHandled = true;
    notifyListeners();
  }

  @visibleForTesting
  void debugSetState({
    bool isLoading = false,
    String? error,
    List<Question> questions = const <Question>[],
    List<int?> selectedAnswers = const <int?>[],
    int currentIndex = 0,
    int? selectedIndex,
    int correctAnswers = 0,
    bool isFinished = false,
    bool postQuizHandled = true,
    QuizDifficulty difficulty = QuizDifficulty.normal,
  }) {
    _isLoading = isLoading;
    _error = error;
    _questions = List<Question>.from(questions);
    _selectedAnswers = List<int?>.from(selectedAnswers);
    _currentIndex = currentIndex;
    _selectedIndex = selectedIndex;
    _correctAnswers = correctAnswers;
    _isFinished = isFinished;
    _postQuizHandled = postQuizHandled;
    _difficulty = difficulty;
    notifyListeners();
  }
}
