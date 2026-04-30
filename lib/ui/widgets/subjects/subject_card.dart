import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/settings/settings_controller.dart';
import '../../../models/subject.dart';
import '../common/app_primitives.dart';

class SubjectCard extends StatelessWidget {
  const SubjectCard({
    super.key,
    required this.subject,
    required this.totalTopics,
    required this.completedTopics,
    required this.accentColor,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Subject subject;
  final int totalTopics;
  final int completedTopics;
  final Color accentColor;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  int get _progressPercent {
    if (totalTopics <= 0) return 0;
    final percent = (completedTopics / totalTopics) * 100;
    return percent.round().clamp(0, 100).toInt();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<SettingsController>().strings;
    final language = context.read<SettingsController>().language;

    return AppSurfaceCard(
      onTap: onTap,
      radius: 28,
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AppIconBadge(
                icon: Icons.menu_book_rounded,
                size: 54,
                iconSize: 26,
                backgroundColor: accentColor,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subject.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF101828),
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$totalTopics ${language.pick(russian: 'тем', kazakh: 'тақырып', english: 'topics')}',
                      style: const TextStyle(
                        color: Color(0xFF667085),
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<_SubjectMenuAction>(
                icon: const Icon(
                  Icons.more_vert_rounded,
                  color: Color(0xFF98A2B3),
                  size: 26,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                onSelected: (value) {
                  switch (value) {
                    case _SubjectMenuAction.edit:
                      onEdit();
                      break;
                    case _SubjectMenuAction.delete:
                      onDelete();
                      break;
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: _SubjectMenuAction.edit,
                    child: Text(t['edit']),
                  ),
                  PopupMenuItem(
                    value: _SubjectMenuAction.delete,
                    child: Text(t['delete']),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                language.pick(
                  russian: 'Прогресс',
                  kazakh: 'Прогресс',
                  english: 'Progress',
                ),
                style: const TextStyle(
                  color: Color(0xFF475467),
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              Text(
                '$_progressPercent%',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: Color(0xFF101828),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppProgressBar(
            value: _progressPercent / 100,
            color: accentColor,
            height: 8,
            backgroundColor: const Color(0xFFF2F4F7),
          ),
        ],
      ),
    );
  }
}

enum _SubjectMenuAction { edit, delete }
