import 'app_language.dart';

// Уровни сложности тестов (от Легкого до Эксперта).
enum QuizDifficulty { easy, normal, hard, expert }

extension QuizDifficultyX on QuizDifficulty {
  String get code {
    switch (this) {
      case QuizDifficulty.easy:
        return 'easy';
      case QuizDifficulty.normal:
        return 'normal';
      case QuizDifficulty.hard:
        return 'hard';
      case QuizDifficulty.expert:
        return 'expert';
    }
  }

  String localizedLabel(AppLanguage language) {
    switch (this) {
      case QuizDifficulty.easy:
        return language.pick(
          russian: 'Легкий',
          kazakh: 'Жеңіл',
          english: 'Easy',
        );
      case QuizDifficulty.normal:
        return language.pick(
          russian: 'Обычный',
          kazakh: 'Қалыпты',
          english: 'Normal',
        );
      case QuizDifficulty.hard:
        return language.pick(
          russian: 'Сложный',
          kazakh: 'Күрделі',
          english: 'Hard',
        );
      case QuizDifficulty.expert:
        return language.pick(
          russian: 'Эксперт',
          kazakh: 'Сарапшы',
          english: 'Expert',
        );
    }
  }

  String localizedPromptHint(AppLanguage language) {
    switch (this) {
      case QuizDifficulty.easy:
        return language.pick(
          russian: 'только базовые и самые простые вопросы',
          kazakh: 'тек базалық және ең қарапайым сұрақтар',
          english: 'only basic and the simplest questions',
        );
      case QuizDifficulty.normal:
        return language.pick(
          russian: 'стандартный учебный уровень без перегруза',
          kazakh: 'қалыпты оқу деңгейі, артық жүктемесіз',
          english: 'a standard academic level without overload',
        );
      case QuizDifficulty.hard:
        return language.pick(
          russian: 'вопросы сложнее обычного, с применением и сравнением',
          kazakh: 'қолдану мен салыстыруы бар күрделірек сұрақтар',
          english: 'harder questions with application and comparison',
        );
      case QuizDifficulty.expert:
        return language.pick(
          russian: 'самые глубокие и сложные вопросы по теме',
          kazakh: 'тақырып бойынша ең терең және күрделі сұрақтар',
          english: 'the deepest and most challenging topic questions',
        );
    }
  }

  String get label => localizedLabel(AppLanguage.russian);
  String get promptHint => localizedPromptHint(AppLanguage.russian);
}

QuizDifficulty quizDifficultyFromCode(String? raw) {
  switch (raw?.trim().toLowerCase()) {
    case 'easy':
      return QuizDifficulty.easy;
    case 'hard':
      return QuizDifficulty.hard;
    case 'expert':
      return QuizDifficulty.expert;
    default:
      return QuizDifficulty.normal;
  }
}
