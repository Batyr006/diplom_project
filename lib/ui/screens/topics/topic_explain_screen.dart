import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/settings/settings_controller.dart';
import '../../../controllers/topics/topic_explain_controller.dart';
import '../../../models/topic.dart';
import '../../theme/app_responsive.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/app_layout.dart';
import '../../widgets/common/app_primitives.dart';
import '../../widgets/dashboard/dashboard_widgets.dart';

// Экран с AI-объяснением учебной темы. Поддерживает адаптивность для разных экранов.
class TopicExplainScreen extends StatefulWidget {
  const TopicExplainScreen({
    super.key,
    required this.topic,
    required this.subjectTitle,
    required this.subjectId,
    this.controller,
    this.autoLoadExplanation = true,
  });

  final Topic topic;
  final String subjectTitle;
  final String subjectId;
  final TopicExplainController? controller;
  final bool autoLoadExplanation;

  @override
  State<TopicExplainScreen> createState() => _TopicExplainScreenState();
}

class _TopicExplainScreenState extends State<TopicExplainScreen> {
  late final TopicExplainController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TopicExplainController();
    _ownsController = widget.controller == null;
    if (widget.autoLoadExplanation) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Автоматически загружаем объяснение при открытии экрана.
        final language = context.read<SettingsController>().language;
        _controller.loadExplanation(
          subjectTitle: widget.subjectTitle,
          topicTitle: widget.topic.title,
          language: language,
        );
      });
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  // Обновляет контент объяснения, запрашивая его у ИИ.
  Future<void> _reload() async {
    final language = context.read<SettingsController>().language;
    await _controller.loadExplanation(
      subjectTitle: widget.subjectTitle,
      topicTitle: widget.topic.title,
      language: language,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Собирает адаптивный интерфейс с прокруткой и шапкой.
    return ChangeNotifierProvider<TopicExplainController>.value(
      value: _controller,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final adaptive = AppResponsiveLayout.of(
              context,
              width: constraints.maxWidth,
            );
            final horizontal = adaptive.horizontalPadding;

            return Consumer<TopicExplainController>(
              builder: (context, controller, _) {
                return RefreshIndicator(
                  onRefresh: _reload,
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Container(
                          width: double.infinity,
                          decoration: const BoxDecoration(
                            gradient: AppTheme.lessonGradient,
                          ),
                          child: SafeArea(
                            bottom: false,
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                horizontal,
                                12,
                                horizontal,
                                adaptive.sectionGap + 8,
                              ),
                              child: DashboardWidthClamp(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        AppHeaderActionButton(
                                          icon: Icons.arrow_back_rounded,
                                          onTap: () =>
                                              Navigator.of(context).pop(),
                                        ),
                                        const Spacer(),
                                        AppHeaderActionButton(
                                          icon: Icons.refresh_rounded,
                                          onTap: controller.isLoading
                                              ? () {}
                                              : () => _reload(),
                                          foregroundColor: controller.isLoading
                                              ? Colors.white54
                                              : Colors.white,
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: adaptive.sectionGap),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Padding(
                                          padding: EdgeInsets.only(top: 3),
                                          child: Icon(
                                            Icons.auto_awesome_outlined,
                                            color: Colors.white,
                                            size: 26,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            widget.topic.title,
                                            maxLines: adaptive.titleMaxLines,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .headlineMedium
                                                ?.copyWith(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w900,
                                                  height: 1.1,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            horizontal,
                            adaptive.sectionGap,
                            horizontal,
                            adaptive.sectionGap + 4,
                          ),
                          child: DashboardWidthClamp(
                            child: AppSurfaceCard(
                              radius: adaptive.largeRadius,
                              padding: EdgeInsets.all(adaptive.cardPadding + 4),
                              child: _ExplainBody(
                                adaptive: adaptive,
                                isLoading: controller.isLoading,
                                error: controller.error,
                                explanation: controller.explanation,
                                emptyText: context
                                    .read<SettingsController>()
                                    .strings['noExplanationYet'],
                                topicTitle: widget.topic.title,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 24)),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _ExplainBody extends StatelessWidget {
  const _ExplainBody({
    required this.adaptive,
    required this.isLoading,
    required this.error,
    required this.explanation,
    required this.emptyText,
    required this.topicTitle,
  });

  final AppResponsiveLayout adaptive;
  final bool isLoading;
  final String? error;
  final String? explanation;
  final String emptyText;
  final String topicTitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (error != null) {
      return Text(
        error!,
        style: textTheme.bodyLarge?.copyWith(
          color: colorScheme.error,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          topicTitle,
          maxLines: adaptive.titleMaxLines,
          overflow: TextOverflow.ellipsis,
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
        ),
        SizedBox(height: adaptive.sectionGap + 4),
        Text(
          (explanation ?? emptyText).trim(),
          style: textTheme.bodyLarge?.copyWith(
            height: 1.65,
            color: colorScheme.onSurface.withValues(alpha: 0.82),
          ),
        ),
      ],
    );
  }
}
