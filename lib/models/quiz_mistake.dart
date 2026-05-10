import 'question.dart';

// Модель ошибки в тесте. Хранит вопрос и выбранный пользователем неправильный ответ.
class QuizMistake {
  final int questionNumber;
  final Question question;
  final int selectedIndex;

  const QuizMistake({
    required this.questionNumber,
    required this.question,
    required this.selectedIndex,
  });

  String get id => '${question.id}_$selectedIndex';

  String get selectedAnswer => question.options[selectedIndex];

  String get correctAnswer => question.options[question.correctIndex];
}
