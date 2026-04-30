import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:my_app/controllers/reminders/reminders_controller.dart';
import 'package:my_app/controllers/results/results_controller.dart';
import 'package:my_app/controllers/settings/settings_controller.dart';
import 'package:my_app/controllers/subjects/subjects_controller.dart';
import 'package:my_app/controllers/topics/topic_explain_controller.dart';
import 'package:my_app/controllers/topics/topic_quiz_controller.dart';
import 'package:my_app/controllers/topics/topics_controller.dart';
import 'package:my_app/models/app_language.dart';
import 'package:my_app/models/app_settings.dart';
import 'package:my_app/models/question.dart';
import 'package:my_app/models/quiz_attempt_record.dart';
import 'package:my_app/models/quiz_difficulty.dart';
import 'package:my_app/models/subject.dart';
import 'package:my_app/models/topic.dart';
import 'package:my_app/ui/screens/subjects/subject_details_screen.dart';
import 'package:my_app/ui/screens/topics/topic_explain_screen.dart';
import 'package:my_app/ui/screens/topics/topic_quiz_screen.dart';
import 'package:my_app/ui/screens/topics/topic_screen.dart';
import 'package:my_app/ui/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Subject details stays stable across phone widths', (
    tester,
  ) async {
    const widths = <double>[360, 390, 430];

    for (final width in widths) {
      final subject = Subject(
        id: 'subject-1',
        title:
            'Advanced Computational Mathematics and Applied Statistics for Real-World Analysis',
        createdAt: DateTime(2024, 1, 1),
      );
      final topics = [
        Topic(
          id: 'topic-1',
          subjectId: subject.id,
          title:
              'Differential Equations for Multi-Step Models with Extended Context',
          createdAt: DateTime(2024, 1, 1),
        ),
        Topic(
          id: 'topic-2',
          subjectId: subject.id,
          title:
              'Probability Distributions and Confidence Intervals in Practice',
          createdAt: DateTime(2024, 1, 2),
        ),
      ];
      final attempts = [
        QuizAttemptRecord(
          id: 'attempt-1',
          subjectId: subject.id,
          subjectTitle: subject.title,
          topicId: 'topic-1',
          topicTitle: topics.first.title,
          difficulty: QuizDifficulty.normal,
          totalQuestions: 5,
          correctAnswers: 4,
          percent: 80,
          createdAt: DateTime(2024, 1, 3),
        ),
      ];

      await _pumpResponsiveScreen(
        tester,
        width: width,
        textScale: 1.15,
        settings: _buildSettings(language: AppLanguage.english),
        subjects: SubjectsController(
          autoLoad: false,
          initialSubjects: [subject],
        ),
        topics: TopicsController(initialTopics: topics),
        results: ResultsController(autoLoad: false, initialAttempts: attempts),
        child: SubjectDetailsScreen(subjectId: subject.id, loadOnInit: false),
      );

      expect(find.text('Import syllabus'), findsOneWidget);
      expect(find.text('Topics'), findsOneWidget);
      _expectNoFlutterExceptions(tester);
    }
  });

  testWidgets('Topic action screen keeps cards stable on phone widths', (
    tester,
  ) async {
    const widths = <double>[360, 390, 430];

    for (final width in widths) {
      final topic = Topic(
        id: 'topic-1',
        subjectId: 'subject-1',
        title:
            'Optimization Strategies for Distributed Systems with Long Descriptive Labels',
        createdAt: DateTime(2024, 1, 1),
      );

      await _pumpResponsiveScreen(
        tester,
        width: width,
        textScale: 1.15,
        settings: _buildSettings(language: AppLanguage.english),
        reminders: RemindersController(autoLoad: false),
        child: TopicScreen(
          topic: topic,
          subjectTitle:
              'Software Architecture and Cloud Engineering for Business Systems',
          subjectId: topic.subjectId,
        ),
      );

      expect(find.text('Explain the topic'), findsOneWidget);
      expect(find.text('Start quiz'), findsOneWidget);
      _expectNoFlutterExceptions(tester);
    }
  });

  testWidgets('Topic explain screen handles long titles and body text', (
    tester,
  ) async {
    const widths = <double>[360, 430];
    final explanationController = TopicExplainController()
      ..debugSetState(
        explanation:
            'This explanation intentionally contains multiple long sentences so the layout '
            'must wrap gracefully across narrower phones without pushing the header or body '
            'outside of the viewport. It also simulates AI-generated educational text with '
            'dense content and several related ideas in one block.',
      );

    for (final width in widths) {
      final topic = Topic(
        id: 'topic-1',
        subjectId: 'subject-1',
        title:
            'Machine Learning Evaluation Metrics for High-Stakes Decision Systems',
        createdAt: DateTime(2024, 1, 1),
      );

      await _pumpResponsiveScreen(
        tester,
        width: width,
        textScale: 1.15,
        settings: _buildSettings(language: AppLanguage.english),
        child: TopicExplainScreen(
          topic: topic,
          subjectTitle: 'Artificial Intelligence',
          subjectId: topic.subjectId,
          controller: explanationController,
          autoLoadExplanation: false,
        ),
      );

      expect(
        find.textContaining('This explanation intentionally'),
        findsOneWidget,
      );
      _expectNoFlutterExceptions(tester);
    }
  });

  testWidgets('Topic quiz keeps question, result, and mistakes layouts stable', (
    tester,
  ) async {
    const widths = <double>[360, 390, 430];
    final topic = Topic(
      id: 'topic-quiz',
      subjectId: 'subject-1',
      title:
          'Network Security Controls and Risk Management with Very Long Topic Titles',
      createdAt: DateTime(2024, 1, 1),
    );
    final questionOne = Question(
      id: 'q1',
      text:
          'Which security control best reduces lateral movement in a segmented enterprise network with multiple trust zones?',
      options: const [
        'Enforcing least-privilege access together with network segmentation and continuous identity verification.',
        'Keeping a single shared administrative credential for every protected internal service.',
        'Allowing unrestricted east-west traffic to reduce operational friction during deployment.',
        'Disabling event logging to improve overall system performance on legacy hosts.',
      ],
      correctIndex: 0,
    );
    final questionTwo = Question(
      id: 'q2',
      text:
          'Which monitoring approach most directly helps incident responders understand the timeline of a credential misuse event?',
      options: const [
        'Turning off audit trails for privileged actions.',
        'Correlating identity, endpoint, and network telemetry in one investigation view.',
        'Reducing password length requirements to speed up user authentication.',
        'Rotating dashboards manually once per quarter.',
      ],
      correctIndex: 1,
    );

    for (final width in widths) {
      final questionController = TopicQuizController()
        ..debugSetState(
          questions: [questionOne],
          selectedAnswers: const [null],
          difficulty: QuizDifficulty.expert,
          postQuizHandled: true,
        );

      await _pumpResponsiveScreen(
        tester,
        width: width,
        textScale: 1.15,
        settings: _buildSettings(language: AppLanguage.english),
        results: ResultsController(autoLoad: false),
        reminders: RemindersController(autoLoad: false),
        child: TopicQuizScreen(
          key: ValueKey('quiz-question-$width'),
          topic: topic,
          subjectTitle:
              'Cybersecurity Governance and Resilient Infrastructure Planning',
          subjectId: topic.subjectId,
          controller: questionController,
          autoStartQuiz: false,
          enablePostQuizActions: false,
        ),
      );

      expect(find.text('Topic quiz'), findsOneWidget);
      _expectNoFlutterExceptions(tester);

      final resultController = TopicQuizController()
        ..debugSetState(
          questions: [questionOne, questionTwo],
          selectedAnswers: const [1, 1],
          currentIndex: 1,
          correctAnswers: 1,
          isFinished: true,
          postQuizHandled: true,
          difficulty: QuizDifficulty.hard,
        );

      await _pumpResponsiveScreen(
        tester,
        width: width,
        textScale: 1.15,
        settings: _buildSettings(language: AppLanguage.english),
        results: ResultsController(autoLoad: false),
        reminders: RemindersController(autoLoad: false),
        child: TopicQuizScreen(
          key: ValueKey('quiz-result-$width'),
          topic: topic,
          subjectTitle:
              'Cybersecurity Governance and Resilient Infrastructure Planning',
          subjectId: topic.subjectId,
          controller: resultController,
          autoStartQuiz: false,
          enablePostQuizActions: false,
        ),
      );

      expect(find.text('Quiz result'), findsOneWidget);
      final mistakesButton = find.widgetWithText(FilledButton, 'My mistakes');
      expect(mistakesButton, findsOneWidget);

      await tester.scrollUntilVisible(
        mistakesButton,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(mistakesButton);
      await tester.pumpAndSettle();

      expect(find.text('Why is this wrong?'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      _expectNoFlutterExceptions(tester);
    }
  });
}

Future<void> _pumpResponsiveScreen(
  WidgetTester tester, {
  required double width,
  required Widget child,
  double textScale = 1.0,
  SettingsController? settings,
  SubjectsController? subjects,
  TopicsController? topics,
  ResultsController? results,
  RemindersController? reminders,
}) async {
  final size = Size(width, 900);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SubjectsController>.value(
          value: subjects ?? SubjectsController(autoLoad: false),
        ),
        ChangeNotifierProvider<TopicsController>.value(
          value: topics ?? TopicsController(),
        ),
        ChangeNotifierProvider<ResultsController>.value(
          value: results ?? ResultsController(autoLoad: false),
        ),
        ChangeNotifierProvider<RemindersController>.value(
          value: reminders ?? RemindersController(autoLoad: false),
        ),
        ChangeNotifierProvider<SettingsController>.value(
          value: settings ?? _buildSettings(),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: child,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
  _expectNoFlutterExceptions(tester);
}

SettingsController _buildSettings({
  AppLanguage language = AppLanguage.english,
}) {
  return SettingsController(
    initialSettings: AppSettings(
      language: language,
      themeMode: ThemeMode.light,
      notificationsEnabled: true,
    ),
    isReady: true,
  );
}

void _expectNoFlutterExceptions(WidgetTester tester) {
  final exceptions = <Object>[];
  Object? exception;

  while ((exception = tester.takeException()) != null) {
    exceptions.add(exception!);
  }

  expect(
    exceptions,
    isEmpty,
    reason: 'Unexpected Flutter exceptions: ${exceptions.join('\n')}',
  );
}
