import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../controllers/settings/settings_controller.dart';
import '../../../controllers/topics/topics_controller.dart';
import '../../../models/app_language.dart';
import '../../../models/syllabus_file_record.dart';
import '../../../models/syllabus_topic_candidate.dart';
import '../../../routes/routes.dart';
import '../../../services/syllabus/syllabus_file_service.dart';
import '../../text/app_strings.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/app_layout.dart';
import '../../widgets/dashboard/dashboard_widgets.dart';

// Экран импорта Syllabus. Позволяет загружать файлы (PDF, DOCX) и с помощью AI извлекать темы для изучения.
class SyllabusImportScreen extends StatefulWidget {
  final String subjectId;
  final String subjectTitle;

  const SyllabusImportScreen({
    super.key,
    required this.subjectId,
    required this.subjectTitle,
  });

  @override
  State<SyllabusImportScreen> createState() => _SyllabusImportScreenState();
}

class _SyllabusImportScreenState extends State<SyllabusImportScreen> {
  static const int _maxImports = 4;

  final _syllabusFileService = SyllabusFileService();
  final _selectedTitles = <String>{};

  List<SyllabusFileRecord> _uploads = const [];
  SyllabusFileRecord? _activeUpload;
  bool _isLoadingUploads = false;
  bool _isUploadingFile = false;
  bool _isSaving = false;
  String? _deletingUploadId;
  String? _error;

  int get _existingTopicsCount =>
      context.read<TopicsController>().topicsBySubject(widget.subjectId).length;

  int get _remainingSlots {
    final left = TopicsController.maxTopicsPerSubject - _existingTopicsCount;
    return left < 0 ? 0 : left;
  }

  List<SyllabusTopicCandidate> get _candidates =>
      _activeUpload?.topics ?? const <SyllabusTopicCandidate>[];

  bool get _canSubmit =>
      !_isSaving && _activeUpload != null && _selectedTitles.isNotEmpty;

  bool get _showSubmitBar => _activeUpload != null && _candidates.isNotEmpty;

  bool get _isProcessingActiveUpload =>
      _activeUpload?.status.trim().toLowerCase() == 'processing';

  @override
  void initState() {
    super.initState();
    _loadUploads();
  }

  // Загружает список ранее загруженных файлов (Syllabus) с сервера
  Future<void> _loadUploads({String? preferredUploadId}) async {
    setState(() => _isLoadingUploads = true);
    try {
      final uploads = await _syllabusFileService.fetchFilesBySubject(
        widget.subjectId,
      );
      if (!mounted) return;

      SyllabusFileRecord? active;
      if (preferredUploadId != null && preferredUploadId.trim().isNotEmpty) {
        for (final item in uploads) {
          if (item.id == preferredUploadId) {
            active = item;
            break;
          }
        }
      }

      active ??= uploads.cast<SyllabusFileRecord?>().firstWhere(
        (item) => item?.isActive == true,
        orElse: () => uploads.isEmpty ? null : uploads.first,
      );

      setState(() {
        _uploads = uploads;
        _activeUpload = active;
        _error = null;
        _selectedTitles
          ..clear()
          ..addAll(
            active?.topics
                    .where((item) => item.isSelected == true)
                    .map((item) => item.title) ??
                const <String>[],
          );
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _uploads = const [];
        _activeUpload = null;
        _selectedTitles.clear();
        _error = _describeError(error);
      });
    } finally {
      if (mounted) {
        setState(() => _isLoadingUploads = false);
      }
    }
  }

  // Открывает диалог выбора файла на устройстве и начинает загрузку на сервер
  Future<void> _pickAndUploadSyllabus() async {
    final language = context.read<SettingsController>().language;
    final result = await FilePicker.platform.pickFiles(
      withData: true,
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'docx', 'txt', 'md', 'rtf'],
    );
    if (!mounted || result == null || result.files.isEmpty) return;

    final pickedFile = result.files.single;
    final fileName = pickedFile.name.trim();
    final fileBytes = pickedFile.bytes;
    if (fileName.isEmpty || fileBytes == null || fileBytes.isEmpty) {
      _showMessage(
        language.pick(
          russian: 'Не удалось получить путь к выбранному файлу.',
          kazakh: 'Таңдалған файлдың жолын алу мүмкін болмады.',
          english: 'Could not access the selected file path.',
        ),
        isError: true,
      );
      return;
    }

    setState(() {
      _isUploadingFile = true;
      _error = null;
      _selectedTitles.clear();
    });

    try {
      final saved = await _syllabusFileService.uploadAndProcessSyllabus(
        subjectId: widget.subjectId,
        subjectTitle: widget.subjectTitle,
        fileName: fileName,
        fileBytes: fileBytes,
        language: language,
      );
      if (!mounted) return;

      await _loadUploads(preferredUploadId: saved.id);
      if (!mounted) return;

      _showMessage(
        saved.extractionSuccess
            ? language.pick(
                russian: 'Syllabus загружен, темы извлечены.',
                kazakh: 'Syllabus жүктелді, тақырыптар шығарылды.',
                english: 'Syllabus uploaded and topics extracted.',
              )
            : (saved.errorMessage?.trim().isNotEmpty == true
                  ? saved.errorMessage!
                  : language.pick(
                      russian: 'Файл загружен, но темы извлечь не удалось.',
                      kazakh:
                          'Файл жүктелді, бірақ тақырыптарды шығару мүмкін болмады.',
                      english:
                          'The file was uploaded, but topics could not be extracted.',
                    )),
        isError: !saved.extractionSuccess,
      );
    } catch (error) {
      if (!mounted) return;
      final details = _describeError(error);
      _showMessage(
        language.pick(
          russian: 'Ошибка загрузки syllabus: $details',
          kazakh: 'Syllabus жүктеу қатесі: $details',
          english: 'Syllabus upload error: $details',
        ),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isUploadingFile = false);
      }
    }
  }

  // Сохраняет выбранные темы в базу данных (прикрепляя их к предмету)
  Future<void> _saveSelectedTopics() async {
    final language = context.read<SettingsController>().language;
    final upload = _activeUpload;

    if (upload == null) {
      _showMessage(
        language.pick(
          russian: 'Сначала загрузи syllabus.',
          kazakh: 'Алдымен syllabus жүкте.',
          english: 'Upload a syllabus first.',
        ),
        isError: true,
      );
      return;
    }

    if (_selectedTitles.isEmpty) {
      _showMessage(
        language.pick(
          russian: 'Выбери хотя бы одну тему.',
          kazakh: 'Кемінде бір тақырып таңда.',
          english: 'Select at least one topic.',
        ),
        isError: true,
      );
      return;
    }

    setState(() => _isSaving = true);
    final topicsController = context.read<TopicsController>();
    var addedCount = 0;

    for (final title in _selectedTitles) {
      final added = await topicsController.addTopic(
        subjectId: widget.subjectId,
        title: title,
        sourceType: 'syllabus',
        sourceFileId: upload.id,
      );
      if (added) {
        addedCount += 1;
      }
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (addedCount > 0) {
      _showMessage(
        language.pick(
          russian: 'Добавлено тем: $addedCount.',
          kazakh: 'Қосылған тақырып саны: $addedCount.',
          english: 'Added topics: $addedCount.',
        ),
      );
      context.pop();
      return;
    }

    _showMessage(
      language.pick(
        russian:
            'Не удалось добавить выбранные темы. Проверь дубликаты и лимит.',
        kazakh:
            'Таңдалған тақырыптарды қосу мүмкін болмады. Қайталанулар мен лимитті тексер.',
        english:
            'Could not add the selected topics. Check duplicates and the limit.',
      ),
      isError: true,
    );
  }

  void _selectUpload(SyllabusFileRecord upload) {
    setState(() {
      _activeUpload = upload;
      _error = null;
      _selectedTitles
        ..clear()
        ..addAll(
          upload.topics
              .where((item) => item.isSelected == true)
              .map((item) => item.title),
        );
    });
  }

  void _toggleCandidate(SyllabusTopicCandidate candidate, bool? selected) {
    final language = context.read<SettingsController>().language;
    if (_isDuplicateCandidate(candidate.title)) {
      _showMessage(
        language.pick(
          russian: 'Тема "${candidate.title}" уже существует.',
          kazakh: '"${candidate.title}" тақырыбы бұрыннан бар.',
          english: 'The topic "${candidate.title}" already exists.',
        ),
        isError: true,
      );
      return;
    }

    if (selected == true &&
        !_selectedTitles.contains(candidate.title) &&
        _selectedTitles.length >= _remainingSlots) {
      _showMessage(
        language.pick(
          russian: 'Можно выбрать только $_remainingSlots тем для добавления.',
          kazakh: 'Қосу үшін тек $_remainingSlots тақырып таңдауға болады.',
          english: 'You can select only $_remainingSlots topics to add.',
        ),
        isError: true,
      );
      return;
    }

    setState(() {
      if (selected == true) {
        _selectedTitles.add(candidate.title);
      } else {
        _selectedTitles.remove(candidate.title);
      }
    });
  }

  // Подтверждает удаление загруженного файла Syllabus (и, по желанию, связанных с ним тем)
  Future<void> _confirmDeleteSyllabus(SyllabusFileRecord file) async {
    final language = context.read<SettingsController>().language;

    final shouldDeleteTopics = await showModalBottomSheet<bool>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                language.pick(
                  russian: 'Удалить syllabus',
                  kazakh: 'Syllabus жою',
                  english: 'Delete syllabus',
                ),
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(file.fileName),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(
                    language.pick(
                      russian: 'Удалить только файл',
                      kazakh: 'Тек файлды жою',
                      english: 'Delete file only',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(
                    language.pick(
                      russian: 'Удалить файл и темы',
                      kazakh: 'Файл мен тақырыптарды жою',
                      english: 'Delete file and topics',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    language.pick(
                      russian: 'Отмена',
                      kazakh: 'Бас тарту',
                      english: 'Cancel',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || shouldDeleteTopics == null) return;

    setState(() => _deletingUploadId = file.id);
    try {
      final topicsController = context.read<TopicsController>();
      await _syllabusFileService.deleteSyllabus(
        file: file,
        deleteImportedTopics: shouldDeleteTopics,
      );
      if (!mounted) return;
      if (shouldDeleteTopics) {
        await topicsController.loadTopicsForSubject(widget.subjectId);
      }
      if (!mounted) return;

      await _loadUploads(
        preferredUploadId: _activeUpload?.id == file.id
            ? null
            : _activeUpload?.id,
      );
      if (!mounted) return;

      _showMessage(
        language.pick(
          russian: shouldDeleteTopics
              ? 'Syllabus и связанные темы удалены.'
              : 'Syllabus удален.',
          kazakh: shouldDeleteTopics
              ? 'Syllabus және байланысты тақырыптар жойылды.'
              : 'Syllabus жойылды.',
          english: shouldDeleteTopics
              ? 'The syllabus and imported topics were deleted.'
              : 'The syllabus was deleted.',
        ),
      );
    } catch (error) {
      if (!mounted) return;
      final details = _describeError(error);
      _showMessage(
        language.pick(
          russian: 'Не удалось удалить syllabus: $details',
          kazakh: 'Syllabus жою мүмкін болмады: $details',
          english: 'Could not delete the syllabus: $details',
        ),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _deletingUploadId = null);
      }
    }
  }

  bool _isDuplicateCandidate(String title) => context
      .read<TopicsController>()
      .hasDuplicateTitle(subjectId: widget.subjectId, title: title);

  String _describeError(Object error) {
    final raw = error.toString().trim();
    if (raw.isEmpty) return '';

    var normalized = raw;
    const prefixes = <String>[
      'Exception: ',
      'Syllabus backend error: ',
      'Backend request failed (400): ',
      'Backend request failed (401): ',
      'Backend request failed (403): ',
      'Backend request failed (404): ',
      'Backend request failed (409): ',
      'Backend request failed (422): ',
      'Backend request failed (500): ',
    ];

    for (final prefix in prefixes) {
      if (normalized.startsWith(prefix)) {
        normalized = normalized.substring(prefix.length).trim();
      }
    }

    return normalized;
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  Color _surfaceColor(BuildContext context) =>
      Theme.of(context).colorScheme.surface;

  Color _borderColor(BuildContext context) =>
      Theme.of(context).colorScheme.outlineVariant;

  Color _primaryTextColor(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface;

  Color _secondaryTextColor(BuildContext context) =>
      Theme.of(context).colorScheme.onSurfaceVariant;

  Color _chipBackgroundColor(BuildContext context) =>
      Theme.of(context).colorScheme.surfaceContainerHighest;

  // Главная функция отрисовки экрана импорта Syllabus
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final language = context.watch<SettingsController>().language;
    final t = context.watch<SettingsController>().strings;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          _buildHero(language),
          Transform.translate(
            offset: const Offset(0, -26),
            child: _buildImportLimitCard(context, language),
          ),
          Transform.translate(
            offset: const Offset(0, -14),
            child: _buildUploadCard(context, language, t),
          ),
          if (_uploads.length > 1) _buildUploadsStrip(context, language),
          Expanded(child: _buildCandidates(context, colorScheme, language)),
        ],
      ),
      bottomNavigationBar: _showSubmitBar
          ? SafeArea(
              minimum: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _canSubmit
                        ? const [Color(0xFF635BFF), Color(0xFFB347F5)]
                        : const [Color(0xFFC7C4F3), Color(0xFFD7C1EC)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1A6E59FF),
                      blurRadius: 20,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: FilledButton.icon(
                  onPressed: _canSubmit ? _saveSelectedTopics : null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    backgroundColor: Colors.transparent,
                    disabledBackgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Icon(
                          Icons.playlist_add_check_rounded,
                          color: Colors.white,
                        ),
                  label: Text(
                    _isSaving
                        ? language.pick(
                            russian: 'Добавляем...',
                            kazakh: 'Қосылып жатыр...',
                            english: 'Adding...',
                          )
                        : language.pick(
                            russian:
                                'Добавить выбранные темы (${_selectedTitles.length})',
                            kazakh:
                                'Таңдалған тақырыптарды қосу (${_selectedTitles.length})',
                            english:
                                'Add selected topics (${_selectedTitles.length})',
                          ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }

  // Отрисовывает верхнюю часть экрана с заголовком и градиентом
  Widget _buildHero(AppLanguage language) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(gradient: AppTheme.brandGradient),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 56),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeaderActionButton(
                icon: Icons.arrow_back_rounded,
                onTap: () => context.pop(),
              ),
              const SizedBox(height: 18),
              Text(
                language.pick(
                  russian: 'Импорт Syllabus',
                  kazakh: 'Syllabus импорттау',
                  english: 'Import Syllabus',
                ),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                language.pick(
                  russian: 'Загрузите файл и извлеките темы с помощью AI',
                  kazakh: 'Файлды жүктеп, AI арқылы тақырыптарды шығарыңыз',
                  english: 'Upload a file and extract topics with AI',
                ),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.92),
                ),
              ),
              if (_isLoadingUploads) ...[
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: const LinearProgressIndicator(minHeight: 5),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // Отрисовывает карточку с прогресс-баром лимита импортов (например, 2 из 4)
  Widget _buildImportLimitCard(BuildContext context, AppLanguage language) {
    final usedImports = _uploads
        .where((upload) => upload.status.trim().toLowerCase() != 'deleted')
        .length;
    final limit = usedImports > _maxImports ? usedImports : _maxImports;
    final progress = limit <= 0 ? 0.0 : (usedImports / limit).clamp(0.0, 1.0);
    final remaining = (limit - usedImports).clamp(0, limit);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: DashboardWidthClamp(
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          decoration: BoxDecoration(
            color: _surfaceColor(context),
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppTheme.cardShadow,
            border: Border.all(color: _borderColor(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.stacked_bar_chart_rounded,
                    color: AppTheme.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      language.pick(
                        russian: 'Лимит импортов',
                        kazakh: 'Импорт лимиті',
                        english: 'Import limit',
                      ),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: _primaryTextColor(context),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push(Routes.syllabusLibrary),
                    child: Text(
                      language.pick(
                        russian: 'Библиотека →',
                        kazakh: 'Кітапхана →',
                        english: 'Library →',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 9,
                        color: const Color(0xFFF4B400),
                        backgroundColor: const Color(0xFFF1F2F6),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    '$usedImports/$limit',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: _primaryTextColor(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                language.pick(
                  russian: 'Осталось импортов: $remaining',
                  kazakh: 'Қалған импорт: $remaining',
                  english: 'Imports left: $remaining',
                ),
                style: TextStyle(
                  color: _secondaryTextColor(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUploadCard(
    BuildContext context,
    AppLanguage language,
    AppStrings t,
  ) {
    final activeUpload = _activeUpload;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Material(
        color: _surfaceColor(context),
        elevation: 10,
        shadowColor: const Color(0x16223B7A),
        borderRadius: BorderRadius.circular(28),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          child: activeUpload == null
              ? Column(
                  children: [
                    Container(
                      width: 86,
                      height: 86,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFE1E5FF),
                      ),
                      child: Icon(
                        _isUploadingFile
                            ? Icons.hourglass_top_rounded
                            : Icons.upload_rounded,
                        size: 42,
                        color: const Color(0xFF5A4BFF),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      t['uploadSyllabus'],
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: _primaryTextColor(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      language.pick(
                        russian: 'Поддерживаются форматы: PDF, DOCX, TXT',
                        kazakh: 'Қолдау көрсетілетін форматтар: PDF, DOCX, TXT',
                        english: 'Supported formats: PDF, DOCX, TXT',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _secondaryTextColor(context),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _buildPrimaryActionButton(
                      onPressed: _isUploadingFile
                          ? null
                          : _pickAndUploadSyllabus,
                      child: Text(
                        _isUploadingFile
                            ? language.pick(
                                russian: 'Загружаем...',
                                kazakh: 'Жүктелуде...',
                                english: 'Uploading...',
                              )
                            : language.pick(
                                russian: 'Выбрать файл',
                                kazakh: 'Файл таңдау',
                                english: 'Choose file',
                              ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: activeUpload.status == 'failed'
                                ? const Color(0xFFFFE8E8)
                                : const Color(0xFFD9F8E6),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            activeUpload.status == 'failed'
                                ? Icons.error_outline_rounded
                                : Icons.description_outlined,
                            color: activeUpload.status == 'failed'
                                ? const Color(0xFFD14343)
                                : const Color(0xFF12A150),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                activeUpload.fileName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      color: _primaryTextColor(context),
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                language.pick(
                                  russian:
                                      'Статус: ${_statusLabel(language, activeUpload.status)}',
                                  kazakh:
                                      'Күйі: ${_statusLabel(language, activeUpload.status)}',
                                  english:
                                      'Status: ${_statusLabel(language, activeUpload.status)}',
                                ),
                                style: TextStyle(
                                  color: _secondaryTextColor(context),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          onPressed: _deletingUploadId == activeUpload.id
                              ? null
                              : () => _confirmDeleteSyllabus(activeUpload),
                          icon: _deletingUploadId == activeUpload.id
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.delete_outline_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _buildInfoChip(
                          context,
                          label: language.pick(
                            russian: 'Тем: ${activeUpload.topics.length}',
                            kazakh: 'Тақырып: ${activeUpload.topics.length}',
                            english: 'Topics: ${activeUpload.topics.length}',
                          ),
                        ),
                        _buildInfoChip(
                          context,
                          label: language.pick(
                            russian: 'Выбрано: ${_selectedTitles.length}',
                            kazakh: 'Таңдалды: ${_selectedTitles.length}',
                            english: 'Selected: ${_selectedTitles.length}',
                          ),
                        ),
                      ],
                    ),
                    if ((activeUpload.errorMessage ?? '')
                        .trim()
                        .isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        activeUpload.errorMessage!,
                        style: TextStyle(
                          color: activeUpload.status == 'failed'
                              ? colorScheme.error
                              : _secondaryTextColor(context),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (_isProcessingActiveUpload)
                      _buildPrimaryActionButton(
                        onPressed: null,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              language.pick(
                                russian: 'AI извлекает темы...',
                                kazakh: 'AI тақырыптарды шығарып жатыр...',
                                english: 'AI is extracting topics...',
                              ),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      _buildPrimaryActionButton(
                        onPressed: _isUploadingFile
                            ? null
                            : _pickAndUploadSyllabus,
                        child: Text(
                          language.pick(
                            russian: 'Загрузить другой файл',
                            kazakh: 'Басқа файл жүктеу',
                            english: 'Choose another file',
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildPrimaryActionButton({
    required VoidCallback? onPressed,
    required Widget child,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: onPressed != null
              ? const [AppTheme.primary, AppTheme.secondary]
              : const [Color(0xFFC7C4F3), Color(0xFFD7C1EC)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: onPressed != null ? AppTheme.cardShadow : null,
      ),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size(double.infinity, 48),
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: child,
      ),
    );
  }

  Widget _buildInfoChip(BuildContext context, {required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _chipBackgroundColor(context),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: _secondaryTextColor(context),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildUploadsStrip(BuildContext context, AppLanguage language) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Row(
            children: [
              Text(
                language.pick(
                  russian: 'Другие загрузки',
                  kazakh: 'Басқа жүктелген файлдар',
                  english: 'Other uploads',
                ),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: _primaryTextColor(context),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 154,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: _uploads.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final upload = _uploads[index];
              final isCurrent = _activeUpload?.id == upload.id;
              final isDeleting = _deletingUploadId == upload.id;

              return SizedBox(
                width: 262,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: isDeleting ? null : () => _selectUpload(upload),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _surfaceColor(context),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isCurrent
                            ? const Color(0xFF6A5CFF)
                            : const Color(0xFFE1E7F0),
                        width: isCurrent ? 1.4 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          upload.fileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: _primaryTextColor(context),
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _statusLabel(language, upload.status),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: isCurrent
                                    ? const Color(0xFF635BFF)
                                    : _secondaryTextColor(context),
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          language.pick(
                            russian: 'Тем: ${upload.topics.length}',
                            kazakh: 'Тақырып: ${upload.topics.length}',
                            english: 'Topics: ${upload.topics.length}',
                          ),
                          style: TextStyle(color: _secondaryTextColor(context)),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: isDeleting
                                    ? null
                                    : () => _selectUpload(upload),
                                child: Text(
                                  language.pick(
                                    russian: 'Открыть',
                                    kazakh: 'Ашу',
                                    english: 'Open',
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              onPressed: isDeleting
                                  ? null
                                  : () => _confirmDeleteSyllabus(upload),
                              icon: isDeleting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCandidates(
    BuildContext context,
    ColorScheme colorScheme,
    AppLanguage language,
  ) {
    if (_error != null) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _buildStateCard(
            context,
            icon: Icons.error_outline_rounded,
            iconColor: colorScheme.error,
            iconBackground: const Color(0xFFFFECEC),
            title: language.pick(
              russian: 'Не удалось загрузить syllabus',
              kazakh: 'Syllabus жүктеу мүмкін болмады',
              english: 'Could not load the syllabus',
            ),
            message: _error!,
          ),
        ],
      );
    }

    if (_isLoadingUploads) {
      return const Center(child: CircularProgressIndicator());
    }

    final activeUpload = _activeUpload;
    if (activeUpload == null) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _buildStateCard(
            context,
            icon: Icons.auto_awesome_rounded,
            iconColor: const Color(0xFF635BFF),
            iconBackground: const Color(0xFFEEF0FF),
            title: language.pick(
              russian: 'Готово к импорту',
              kazakh: 'Импортқа дайын',
              english: 'Ready to import',
            ),
            message: language.pick(
              russian:
                  'Загрузи syllabus-файл сверху, и найденные темы появятся здесь.',
              kazakh:
                  'Жоғарыдан syllabus-файл жүкте, табылған тақырыптар осы жерде шығады.',
              english:
                  'Upload a syllabus file above and the extracted topics will appear here.',
            ),
          ),
        ],
      );
    }

    if (_isProcessingActiveUpload) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _buildStateCard(
            context,
            icon: Icons.auto_awesome_rounded,
            iconColor: const Color(0xFF635BFF),
            iconBackground: const Color(0xFFEEF0FF),
            title: language.pick(
              russian: 'AI обрабатывает файл',
              kazakh: 'AI файлды өңдеп жатыр',
              english: 'AI is processing the file',
            ),
            message: language.pick(
              russian: 'Это займет несколько секунд.',
              kazakh: 'Бұл бірнеше секунд уақыт алады.',
              english: 'This can take a few seconds.',
            ),
            trailing: const Padding(
              padding: EdgeInsets.only(top: 12),
              child: LinearProgressIndicator(minHeight: 6),
            ),
          ),
        ],
      );
    }

    if (_candidates.isEmpty) {
      final message = (activeUpload.errorMessage ?? '').trim().isNotEmpty
          ? activeUpload.errorMessage!
          : language.pick(
              russian: 'Темы для этого syllabus пока не найдены.',
              kazakh: 'Бұл syllabus үшін тақырыптар әлі табылмады.',
              english: 'No topics were found for this syllabus yet.',
            );

      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _buildStateCard(
            context,
            icon: activeUpload.status == 'failed'
                ? Icons.error_outline_rounded
                : Icons.info_outline_rounded,
            iconColor: activeUpload.status == 'failed'
                ? colorScheme.error
                : const Color(0xFF635BFF),
            iconBackground: activeUpload.status == 'failed'
                ? const Color(0xFFFFECEC)
                : const Color(0xFFEEF0FF),
            title: language.pick(
              russian: activeUpload.status == 'failed'
                  ? 'Извлечение не удалось'
                  : 'Темы еще не получены',
              kazakh: activeUpload.status == 'failed'
                  ? 'Тақырыптарды шығару сәтсіз аяқталды'
                  : 'Тақырыптар әлі алынбады',
              english: activeUpload.status == 'failed'
                  ? 'Extraction failed'
                  : 'Topics are not available yet',
            ),
            message: message,
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
          decoration: BoxDecoration(
            color: _surfaceColor(context),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: _borderColor(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      language.pick(
                        russian: 'Найдено тем: ${_candidates.length}',
                        kazakh: 'Табылған тақырыптар: ${_candidates.length}',
                        english: 'Found topics: ${_candidates.length}',
                      ),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: _primaryTextColor(context),
                      ),
                    ),
                  ),
                  Text(
                    language.pick(
                      russian: '${_selectedTitles.length} выбрано',
                      kazakh: '${_selectedTitles.length} таңдалды',
                      english: '${_selectedTitles.length} selected',
                    ),
                    style: TextStyle(
                      color: _secondaryTextColor(context),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                language.pick(
                  russian: 'Можно добавить еще $_remainingSlots тем.',
                  kazakh:
                      'Импортқа әлі $_remainingSlots тақырып қосуға болады.',
                  english: 'You can still add $_remainingSlots topics.',
                ),
                style: TextStyle(
                  color: _secondaryTextColor(context),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              for (var index = 0; index < _candidates.length; index++) ...[
                _buildCandidateTile(
                  context,
                  colorScheme,
                  language,
                  _candidates[index],
                ),
                if (index != _candidates.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStateCard(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required Color iconBackground,
    required String title,
    required String message,
    Widget? trailing,
  }) {
    final trailingWidgets = trailing == null
        ? const <Widget>[]
        : <Widget>[trailing];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _surfaceColor(context),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _borderColor(context)),
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, color: iconColor, size: 28),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: _primaryTextColor(context),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: _secondaryTextColor(context),
              height: 1.45,
            ),
          ),
          ...trailingWidgets,
        ],
      ),
    );
  }

  Widget _buildCandidateTile(
    BuildContext context,
    ColorScheme colorScheme,
    AppLanguage language,
    SyllabusTopicCandidate candidate,
  ) {
    final isDuplicate = _isDuplicateCandidate(candidate.title);
    final isSelected = _selectedTitles.contains(candidate.title);
    final isImported = candidate.isImported == true;

    return CheckboxListTile(
      value: isSelected || isImported,
      contentPadding: const EdgeInsets.symmetric(vertical: 6),
      controlAffinity: ListTileControlAffinity.leading,
      activeColor: const Color(0xFF635BFF),
      checkboxShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
      ),
      onChanged: isDuplicate || isImported
          ? null
          : (value) => _toggleCandidate(candidate, value),
      title: Text(
        candidate.title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: isImported
              ? _secondaryTextColor(context)
              : _primaryTextColor(context),
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if ((candidate.note ?? '').trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                candidate.note!,
                style: TextStyle(color: _secondaryTextColor(context)),
              ),
            ),
          if (isImported)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                language.pick(
                  russian: 'Уже импортирована из этого syllabus',
                  kazakh: 'Осы syllabus-тен бұрын импортталған',
                  english: 'Already imported from this syllabus',
                ),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: const Color(0xFF635BFF)),
              ),
            )
          else if (isDuplicate)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                language.pick(
                  russian: 'Уже добавлена в этот предмет',
                  kazakh: 'Бұл пәнге бұрыннан қосылған',
                  english: 'Already added to this subject',
                ),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }

  String _statusLabel(AppLanguage language, String status) {
    switch (status.trim().toLowerCase()) {
      case 'ready':
        return language.pick(
          russian: 'готово',
          kazakh: 'дайын',
          english: 'ready',
        );
      case 'processing':
        return language.pick(
          russian: 'обработка',
          kazakh: 'өңделуде',
          english: 'processing',
        );
      case 'failed':
        return language.pick(
          russian: 'ошибка',
          kazakh: 'қате',
          english: 'failed',
        );
      case 'deleted':
        return language.pick(
          russian: 'удалено',
          kazakh: 'жойылған',
          english: 'deleted',
        );
      default:
        return language.pick(
          russian: 'загружено',
          kazakh: 'жүктелген',
          english: 'uploaded',
        );
    }
  }
}
