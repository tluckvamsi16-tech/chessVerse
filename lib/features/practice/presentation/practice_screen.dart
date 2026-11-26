import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/icons.dart';
import '../../../core/utils/nav.dart';
import '../../../core/widgets/glass.dart';
import '../../learn/data/content_repository.dart';
import '../../learn/domain/content_models.dart';
import '../../profile/application/profile_controller.dart';
import 'puzzle_screen.dart';

class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(contentProvider);
    final profile = ref.watch(profileProvider);
    final t = Theme.of(context).textTheme;
    final cats = PuzzleCategory.all.where((c) => content.puzzlesIn(c.id).isNotEmpty).toList();
    return AppScaffold(
      title: 'Practice Positions',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          GlassCard(
            child: Row(
              children: [
                ProgressRing(
                  value: content.puzzles.isEmpty ? 0 : profile.solvedPuzzles.length / content.puzzles.length,
                  size: 70,
                  child: Text('${profile.puzzleRating}', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Puzzle rating', style: t.titleMedium),
                      Text('${profile.solvedPuzzles.length} of ${content.puzzles.length} positions solved', style: t.bodySmall),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: () => pushPage(context, const PuzzleScreen(category: null)),
                        icon: const Icon(Icons.shuffle_rounded),
                        label: const Text('Mixed training'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.15,
            ),
            itemCount: cats.length,
            itemBuilder: (context, i) {
              final c = cats[i];
              final list = content.puzzlesIn(c.id);
              final solved = list.where((p) => profile.solvedPuzzles.contains(p.id)).length;
              return EntranceFade(
                index: i,
                child: GlassCard(
                  padding: const EdgeInsets.all(14),
                  onTap: () => pushPage(context, PuzzleScreen(category: c.id)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconBadge(icon: iconFor(c.icon), size: 38, gradient: AppColors.gradientFor(i)),
                      const Spacer(),
                      Text(c.title, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(c.subtitle, style: t.bodySmall?.copyWith(fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(value: list.isEmpty ? 0 : solved / list.length, minHeight: 5),
                      ),
                      const SizedBox(height: 4),
                      Text('$solved / ${list.length}', style: t.labelSmall),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
