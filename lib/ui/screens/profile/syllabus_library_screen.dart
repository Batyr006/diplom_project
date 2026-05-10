import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../controllers/settings/settings_controller.dart';
import '../../../controllers/subjects/subjects_controller.dart';
import '../../../models/app_language.dart';
import '../../../models/subject.dart';
import '../../../models/syllabus_file_record.dart';
import '../../../routes/routes.dart';
import '../../../services/syllabus/syllabus_file_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dashboard/dashboard_widgets.dart';

// Экран библиотеки силлабусов: управление загруженными файлами.
class SyllabusLibraryScreen extends StatefulWidget {
  const SyllabusLibraryScreen({super.key});

  @override
  State<SyllabusLibraryScreen> createState() => _SyllabusLibraryScreenState();
}

class _SyllabusLibraryScreenState extends State<SyllabusLibraryScreen> {
  static const int _maxImports = 4;

  final SyllabusFileService _syllabusFileService = SyllabusFileService();

  List<SyllabusFileRecord> _files = const [];
  bool _loading = true;
  String? _error;
  String? _deletingId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SubjectsController>().loadSubjects();
      _loadFiles();
    });
  }

  // Загружает список файлов с сервера.
  Future<void> _loadFiles() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final files = await _syllabusFileService.fetchAllFiles();
      if (!mounted) return;
      setState(() => _files = files);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _describeError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Удаляет файл (и опционально связанные темы).
  Future<void> _deleteFile(SyllabusFileRecord file) async {
    final language = context.read<SettingsController>().language;
    final shouldDeleteTopics = await showModalBottomSheet<bool>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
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
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Text(
                file.fileName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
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
              const SizedBox(height: 10),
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
              const SizedBox(height: 10),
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

    setState(() => _deletingId = file.id);
    try {
      await _syllabusFileService.deleteSyllabus(
        file: file,
        deleteImportedTopics: shouldDeleteTopics,
      );
      await _loadFiles();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_describeError(error))));
    } finally {
      if (mounted) setState(() => _deletingId = null);
    }
  }

  // Открывает выбор предмета для начала нового импорта.
  Future<void> _openImport() async {
    final language = context.read<SettingsController>().language;
    final subjectsController = context.read<SubjectsController>();
    if (subjectsController.subjects.isEmpty) {
      await subjectsController.loadSubjects();
    }
    if (!mounted) return;

    final subjects = subjectsController.subjects;
    if (subjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            language.pick(
              russian: 'Сначала создайте предмет.',
              kazakh: 'Алдымен пән жасаңыз.',
              english: 'Create a subject first.',
            ),
          ),
        ),
      );
      return;
    }

    final selected = await showModalBottomSheet<Subject>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                language.pick(
                  russian: 'Выберите предмет',
                  kazakh: 'Пәнді таңдаңыз',
                  english: 'Choose subject',
                ),
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              for (final subject in subjects)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.menu_book_rounded),
                  title: Text(subject.title),
                  onTap: () => Navigator.of(context).pop(subject),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || selected == null) return;

    context.push(
      '${Routes.subjects}/${selected.id}/${Routes.syllabusImport}',
      extra: {'subjectTitle': selected.title},
    );
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<SettingsController>().language;
    final subjects = context.watch<SubjectsController>().subjects;
    final subjectTitles = {
      for (final subject in subjects) subject.id: subject.title,
    };
    final usedImports = _files
        .where((file) => file.status.trim().toLowerCase() != 'deleted')
        .length;
    final limit = usedImports > _maxImports ? usedImports : _maxImports;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: RefreshIndicator(
        onRefresh: _loadFiles,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: _LibraryHeader(
                language: language,
                onBack: () => context.pop(),
              ),
            ),
            SliverToBoxAdapter(
              child: Transform.translate(
                offset: const Offset(0, -12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: DashboardWidthClamp(
                    child: _LimitCard(
                      language: language,
                      used: usedImports,
                      limit: limit,
                      onImport: _openImport,
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Transform.translate(
                offset: const Offset(0, -8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: DashboardWidthClamp(
                    child: _SectionHeading(
                      language: language,
                      count: _files.length,
                    ),
                  ),
                ),
              ),
            ),
            if (_loading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                  child: DashboardWidthClamp(
                    child: _StatePanel(
                      icon: Icons.error_outline_rounded,
                      title: language.pick(
                        russian: 'Историю загрузок открыть не удалось',
                        kazakh: 'Жүктеу тарихын ашу мүмкін болмады',
                        english: 'Could not load upload history',
                      ),
                      message: _error!,
                    ),
                  ),
                ),
              )
            else if (_files.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                  child: DashboardWidthClamp(
                    child: _StatePanel(
                      icon: Icons.description_outlined,
                      title: language.pick(
                        russian: 'Syllabus ещё не загружены',
                        kazakh: 'Syllabus әлі жүктелмеген',
                        english: 'No syllabi uploaded yet',
                      ),
                      message: language.pick(
                        russian:
                            'Загрузите файл из экрана импорта, и он появится здесь.',
                        kazakh:
                            'Импорт экранынан файл жүктеңіз, ол осында шығады.',
                        english:
                            'Upload a file from the import screen and it will appear here.',
                      ),
                    ),
                  ),
                ),
              )
            else
              SliverList.separated(
                itemCount: _files.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final file = _files[index];
                  return Padding(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      index == 0 ? 6 : 0,
                      20,
                      index == _files.length - 1 ? 20 : 0,
                    ),
                    child: DashboardWidthClamp(
                      child: _SyllabusHistoryCard(
                        file: file,
                        language: language,
                        subjectTitle:
                            subjectTitles[file.subjectId] ??
                            language.pick(
                              russian: 'Предмет',
                              kazakh: 'Пән',
                              english: 'Subject',
                            ),
                        isDeleting: _deletingId == file.id,
                        onDelete: () => _deleteFile(file),
                      ),
                    ),
                  );
                },
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 34),
                child: DashboardWidthClamp(
                  child: _HowItWorksPanel(language: language),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _describeError(Object error) {
    final raw = error.toString().trim();
    if (raw.startsWith('Exception: ')) {
      return raw.substring('Exception: '.length).trim();
    }
    return raw.isEmpty ? 'Unknown error' : raw;
  }
}

class _LibraryHeader extends StatelessWidget {
  const _LibraryHeader({required this.language, required this.onBack});

  final AppLanguage language;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(gradient: AppTheme.brandGradient),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 58),
          child: DashboardWidthClamp(
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: IconButton(
                    onPressed: onBack,
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Библиотека Syllabus',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        language.pick(
                          russian: 'Управление загруженными программами',
                          kazakh: 'Жүктелген бағдарламаларды басқару',
                          english: 'Manage uploaded syllabi',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LimitCard extends StatelessWidget {
  const _LimitCard({
    required this.language,
    required this.used,
    required this.limit,
    required this.onImport,
  });

  final AppLanguage language;
  final int used;
  final int limit;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final progress = limit <= 0 ? 0.0 : (used / limit).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  language.pick(
                    russian: 'Лимит импортов',
                    kazakh: 'Импорт лимиті',
                    english: 'Import limit',
                  ),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '$used/$limit',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppTheme.secondary,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            language.pick(
              russian: 'Использовано в этом месяце',
              kazakh: 'Осы айда пайдаланылды',
              english: 'Used this month',
            ),
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              color: const Color(0xFFF4B400),
              backgroundColor: const Color(0xFFF1F2F6),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  language.pick(
                    russian: 'Осталось: ${(limit - used).clamp(0, limit)}',
                    kazakh: 'Қалды: ${(limit - used).clamp(0, limit)}',
                    english: 'Left: ${(limit - used).clamp(0, limit)}',
                  ),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: onImport,
                icon: const Icon(Icons.upload_rounded, size: 18),
                label: Text(
                  language.pick(
                    russian: 'Импортировать',
                    kazakh: 'Импорттау',
                    english: 'Import',
                  ),
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Помощник для адаптивной верстки. Содержит размеры отступов и радиусов для разных экранов.
class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.language, required this.count});

  final AppLanguage language;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            language.pick(
              russian: 'Загруженные силлабусы',
              kazakh: 'Жүктелген syllabus',
              english: 'Uploaded syllabi',
            ),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        Text(
          language.pick(
            russian: '$count файлов',
            kazakh: '$count файл',
            english: '$count files',
          ),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _SyllabusHistoryCard extends StatelessWidget {
  const _SyllabusHistoryCard({
    required this.file,
    required this.language,
    required this.subjectTitle,
    required this.isDeleting,
    required this.onDelete,
  });

  final SyllabusFileRecord file;
  final AppLanguage language;
  final String subjectTitle;
  final bool isDeleting;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final status = file.status.trim().toLowerCase();
    final failed = status == 'failed';
    final importedCount = file.topics
        .where((topic) => topic.isImported == true)
        .length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: failed
                      ? const Color(0xFFFFE7D6)
                      : const Color(0xFFE8F1FF),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.description_outlined,
                  color: failed
                      ? const Color(0xFFF97316)
                      : const Color(0xFF2E75FF),
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subjectTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        _StatusPill(status: status, language: language),
                        const SizedBox(width: 8),
                        Text(
                          _formatSize(file.sizeBytes),
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: isDeleting ? null : onDelete,
                icon: isDeleting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.delete_outline_rounded),
                color: AppTheme.danger,
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFFFFF1F3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MetricBlock(
                  value: '${file.topics.length}',
                  label: language.pick(
                    russian: 'Извлечено',
                    kazakh: 'Шығарылды',
                    english: 'Extracted',
                  ),
                ),
              ),
              Expanded(
                child: _MetricBlock(
                  value: '$importedCount',
                  valueColor: AppTheme.success,
                  label: language.pick(
                    russian: 'Добавлено',
                    kazakh: 'Қосылды',
                    english: 'Added',
                  ),
                ),
              ),
              Expanded(
                child: _MetricBlock(
                  icon: Icons.calendar_today_outlined,
                  value: _formatDate(file.createdAt),
                  label: language.pick(
                    russian: 'Дата',
                    kazakh: 'Күні',
                    english: 'Date',
                  ),
                ),
              ),
            ],
          ),
          if (failed && (file.errorMessage ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEEF0),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: AppTheme.danger,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      file.errorMessage!,
                      style: const TextStyle(
                        color: Color(0xFF9F1F2E),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatSize(int? bytes) {
    if (bytes == null || bytes <= 0) return '— MB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month';
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status, required this.language});

  final String status;
  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final failed = status == 'failed';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: failed ? const Color(0xFFFFE9EC) : const Color(0xFFE8FAEF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: failed ? const Color(0xFFFFCBD2) : const Color(0xFFC6F0D5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            failed ? Icons.error_outline_rounded : Icons.check_rounded,
            size: 14,
            color: failed ? AppTheme.danger : AppTheme.success,
          ),
          const SizedBox(width: 5),
          Text(
            failed
                ? language.pick(
                    russian: 'Ошибка',
                    kazakh: 'Қате',
                    english: 'Failed',
                  )
                : language.pick(
                    russian: 'Завершено',
                    kazakh: 'Аяқталды',
                    english: 'Completed',
                  ),
            style: TextStyle(
              color: failed ? AppTheme.danger : AppTheme.success,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricBlock extends StatelessWidget {
  const _MetricBlock({
    required this.value,
    required this.label,
    this.valueColor,
    this.icon,
  });

  final String value;
  final String label;
  final Color? valueColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 15,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: valueColor ?? Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _HowItWorksPanel extends StatelessWidget {
  const _HowItWorksPanel({required this.language});

  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final steps = [
      language.pick(
        russian: 'Загрузите файл с учебной программой (PDF, DOCX, TXT)',
        kazakh: 'Оқу бағдарламасы файлын жүктеңіз (PDF, DOCX, TXT)',
        english: 'Upload a syllabus file (PDF, DOCX, TXT)',
      ),
      language.pick(
        russian: 'AI автоматически извлечёт темы и разделы',
        kazakh: 'AI тақырыптар мен бөлімдерді автоматты түрде шығарады',
        english: 'AI extracts topics and sections automatically',
      ),
      language.pick(
        russian: 'Выберите нужные темы для добавления в предмет',
        kazakh: 'Пәнге қосылатын тақырыптарды таңдаңыз',
        english: 'Choose topics to add to the subject',
      ),
      language.pick(
        russian: 'Лимит обновляется каждый месяц автоматически',
        kazakh: 'Лимит ай сайын автоматты түрде жаңарады',
        english: 'The limit refreshes automatically each month',
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? colorScheme.surface : const Color(0xFFF4F1FF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? colorScheme.outlineVariant : const Color(0xFFE8DEFF),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.download_rounded, color: AppTheme.primary),
              const SizedBox(width: 10),
              Text(
                language.pick(
                  russian: 'Как это работает?',
                  kazakh: 'Бұл қалай жұмыс істейді?',
                  english: 'How does it work?',
                ),
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var index = 0; index < steps.length; index++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${index + 1}.',
                  style: const TextStyle(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    steps[index],
                    style: const TextStyle(
                      height: 1.35,
                    ).copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            if (index != steps.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _StatePanel extends StatelessWidget {
  const _StatePanel({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppTheme.primary, size: 34),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
