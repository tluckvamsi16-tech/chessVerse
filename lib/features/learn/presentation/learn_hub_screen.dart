import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/nav.dart';
import '../../../core/widgets/board/chess_board.dart';
import '../../../core/widgets/glass.dart';
import '../../profile/application/profile_controller.dart';
import '../data/content_repository.dart';
import 'lesson_list_screen.dart';
import 'master_game_screen.dart';
import 'opening_list_screen.dart';

class LearnHubScreen extends ConsumerWidget {
  const LearnHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(contentProvider);
    final profile = ref.watch(profileProvider);
    final t = Theme.of(context).textTheme;

    double frac(Iterable<String> refs) {
      final list = refs.toList();
      if (list.isEmpty) return 0;
      return list.where(profile.completed.contains).length / list.length;
    }

    final openingRefs = content.openingAcademy.map((o) => '${o.isGambit ? 'gambit' : 'opening'}:${o.id}');
    final gambitRefs = content.gambitAcademy.map((o) => 'gambit:${o.id}');
    String lessonsRef(String c) => c;
    Iterable<String> lessonRefs(String c) => content.lessonsIn(lessonsRef(c)).map((l) => 'lesson:${l.id}');

    final sections = [
      (
        'Opening Academy',
        '${content.openingAcademy.length} openings · history, ideas, plans & quizzes',
        Icons.auto_stories_rounded,
        AppColors.brandGradient,
        frac(openingRefs),
        () => pushPage(context, const OpeningListScreen(gambits: false)),
        'rnbqkbnr/pppp1ppp/8/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R b KQkq - 1 2',
      ),
      (
        'Gambit Academy',
        '${content.gambitAcademy.length} gambits · traps, risks & counter-play',
        Icons.whatshot_rounded,
        AppColors.warmGradient,
        frac(gambitRefs),
        () => pushPage(context, const OpeningListScreen(gambits: true)),
        'rnbqkbnr/pppp1ppp/8/4p3/4PP2/8/PPPP2PP/RNBQKBNR b KQkq - 0 2',
      ),
      (
        'Tactics',
        'Forks, pins, skewers, decoys & more',
        Icons.bolt_rounded,
        AppColors.goldGradient,
        frac(lessonRefs('tactics')),
        () => pushPage(context, const LessonListScreen(category: 'tactics', title: 'Tactics')),
        'r3k3/pp3ppp/8/1N6/8/8/PPP2PPP/4K3 w - - 0 1',
      ),
      (
        'Endgames',
        'King & pawn, opposition, rook endings…',
        Icons.hourglass_bottom_rounded,
        AppColors.greenGradient,
        frac(lessonRefs('endgames')),
        () => pushPage(context, const LessonListScreen(category: 'endgames', title: 'Endgames')),
        '1K1k4/1P6/8/8/8/8/r7/2R5 w - - 0 1',
      ),
    ];

    final small = [
      ('Basics', Icons.grid_view_rounded, 'basics', AppColors.gradientFor(4)),
      ('Checkmates', Icons.flag_rounded, 'checkmates', AppColors.gradientFor(5)),
      ('Strategy', Icons.psychology_rounded, 'strategy', AppColors.gradientFor(0)),
    ];

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
        children: [
          Text('Learn', style: t.headlineMedium),
          Text('Understand chess — don\'t just memorise it.', style: t.bodyMedium),
          const SizedBox(height: 14),
          for (var i = 0; i < sections.length; i++)
            EntranceFade(
              index: i,
              child: GlassCard(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                onTap: sections[i].$6,
                child: Row(
                  children: [
                    Stack(
                      children: [
                        MiniBoard(fen: sections[i].$7, size: 84),
                        Positioned(right: 4, bottom: 4, child: IconBadge(icon: sections[i].$3, size: 28, gradient: sections[i].$4)),
                      ],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(sections[i].$1, style: t.titleMedium),
                          const SizedBox(height: 2),
                          Text(sections[i].$2, style: t.bodySmall),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(value: sections[i].$5, minHeight: 6),
                          ),
                          const SizedBox(height: 4),
                          Text('${(sections[i].$5 * 100).round()}% complete', style: t.labelSmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Row(
            children: [
              for (var i = 0; i < small.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: EntranceFade(
                    index: 4 + i,
                    child: GlassCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => pushPage(context, LessonListScreen(category: small[i].$3, title: small[i].$1)),
                      child: Column(
                        children: [
                          IconBadge(icon: small[i].$2, gradient: small[i].$4),
                          const SizedBox(height: 8),
                          Text(small[i].$1, style: t.titleSmall),
                          Text('${(frac(lessonRefs(small[i].$3)) * 100).round()}%', style: t.labelSmall),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SectionHeader('Master games', subtitle: 'Replay immortal games with commentary'),
          for (var i = 0; i < content.masters.length; i++)
            EntranceFade(
              index: 7 + i,
              child: GlassCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                onTap: () => pushPage(context, MasterGameScreen(game: content.masters[i])),
                child: Row(
                  children: [
                    IconBadge(icon: Icons.museum_rounded, gradient: AppColors.gradientFor(i + 2)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(content.masters[i].title, style: t.titleSmall),
                          Text('${content.masters[i].white} – ${content.masters[i].black}, ${content.masters[i].year}',
                              style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                    if (profile.completed.contains('master:${content.masters[i].id}'))
                      const Icon(Icons.check_circle_rounded, color: AppColors.success)
                    else
                      const Icon(Icons.play_circle_outline_rounded),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
