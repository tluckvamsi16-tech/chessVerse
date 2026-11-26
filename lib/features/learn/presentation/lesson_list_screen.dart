import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/icons.dart';
import '../../../core/utils/nav.dart';
import '../../../core/widgets/glass.dart';
import '../../profile/application/profile_controller.dart';
import '../data/content_repository.dart';
import 'lesson_player_screen.dart';

class LessonListScreen extends ConsumerWidget {
  const LessonListScreen({super.key, required this.category, required this.title});

  final String category;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lessons = ref.watch(contentProvider).lessonsIn(category);
    final profile = ref.watch(profileProvider);
    final t = Theme.of(context).textTheme;
    return AppScaffold(
      title: title,
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        itemCount: lessons.length,
        itemBuilder: (context, i) {
          final l = lessons[i];
          final ref0 = 'lesson:${l.id}';
          final done = profile.completed.contains(ref0);
          final perfect = profile.perfect.contains(ref0);
          return EntranceFade(
            index: i,
            child: GlassCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              onTap: () => pushPage(context, LessonPlayerScreen(lesson: l, completionRef: ref0)),
              child: Row(
                children: [
                  IconBadge(icon: iconFor(l.icon), gradient: AppColors.gradientFor(i)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.title, style: t.titleMedium),
                        Text(l.subtitle, style: t.bodySmall),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Pill(label: ['', 'Beginner', 'Intermediate', 'Advanced'][l.level.clamp(1, 3)], color: AppColors.cyan),
                            const SizedBox(width: 6),
                            Pill(label: '${l.steps.length} steps', color: AppColors.primary),
                            const SizedBox(width: 6),
                            Pill(label: '+${l.xp} XP', color: AppColors.amber),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (perfect)
                    const Icon(Icons.workspace_premium_rounded, color: AppColors.amber)
                  else if (done)
                    const Icon(Icons.check_circle_rounded, color: AppColors.success)
                  else
                    const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
