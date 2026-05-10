import 'package:flutter/foundation.dart';

import '../../models/app_language.dart';
import '../../services/ai/ai_explain_service.dart';

// Контроллер для получения объяснений темы от ИИ (генерация контента).
class TopicExplainController extends ChangeNotifier {
  final AiExplainService _service;

  TopicExplainController({AiExplainService? service})
    : _service = service ?? AiExplainService();

  bool _isLoading = false;
  String? _explanation;
  String? _error;

  bool get isLoading => _isLoading;
  String? get explanation => _explanation;
  String? get error => _error;

  Future<void> loadExplanation({
    required String subjectTitle,
    required String topicTitle,
    required AppLanguage language,
  }) async {
    _isLoading = true;
    _error = null;
    _explanation = null;
    notifyListeners();

    try {
      final result = await _service.explainTopic(
        subjectTitle: subjectTitle,
        topicTitle: topicTitle,
        language: language,
      );

      _explanation = result;
    } catch (error) {
      final raw = error.toString().replaceFirst('Exception: ', '').trim();
      _error = raw.isNotEmpty
          ? raw
          : language.pick(
              russian: 'Не удалось загрузить объяснение',
              kazakh: 'Түсіндірмені жүктеу мүмкін болмады',
              english: 'Could not load the explanation',
            );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _isLoading = false;
    _error = null;
    _explanation = null;
    notifyListeners();
  }

  @visibleForTesting
  void debugSetState({
    bool isLoading = false,
    String? explanation,
    String? error,
  }) {
    _isLoading = isLoading;
    _explanation = explanation;
    _error = error;
    notifyListeners();
  }
}
