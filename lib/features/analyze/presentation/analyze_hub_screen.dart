import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chess/chess_types.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/nav.dart';
import '../../../core/widgets/board/chess_board.dart';
import '../../../core/widgets/glass.dart';
import '../../play/data/game_repository.dart';
import '../../play/presentation/match_history_screen.dart';
import 'analysis_board_screen.dart';
import 'game_analysis_screen.dart';

class AnalyzeHubScreen extends ConsumerWidget {
  const AnalyzeHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(gamesProvider);
    final repo = ref.watch(gameRepositoryProvider);
    final t = Theme.of(context).textTheme;
    final last = games.isEmpty ? null : games.first;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
        children: [
          Text('Analyze', style: t.headlineMedium),
          Text('Accuracy, mistakes and brilliant moves — powered by your local engine.', style: t.bodyMedium),
          const SizedBox(height: 16),
          EntranceFade(
            child: GlassCard(
              gradient: LinearGradient(colors: [AppColors.primary.withValues(alpha: 0.7), AppColors.pink.withValues(alpha: 0.5)]),
              onTap: last == null ? null : () => pushPage(context, GameAnalysisScreen(recordId: last.id)),
              child: Row(
                children: [
                  if (last != null)
                    MiniBoard(fen: last.toGame().position.fen, size: 90, orientation: last.playerSide ?? Side.white)
                  else
                    const IconBadge(icon: Icons.insights_rounded, size: 70),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Review last game', style: t.titleLarge?.copyWith(color: Colors.white)),
                        const SizedBox(height: 4),
                        Text(
                          last == null ? 'Play a game first — it will appear here.' : '${last.white} vs ${last.black} · ${last.outcomeLabel}',
                          style: t.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
                        ),
                      ],
                    ),
                  ),
                  if (last != null) const Icon(Icons.arrow_forward_rounded, color: Colors.white),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: EntranceFade(
                  index: 1,
                  child: GlassCard(
                    onTap: () => pushPage(context, const AnalysisBoardScreen()),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const IconBadge(icon: Icons.dashboard_customize_rounded, gradient: AppColors.greenGradient),
                        const SizedBox(height: 12),
                        Text('Analysis board', style: t.titleMedium),
                        Text('Explore lines, import FEN/PGN', style: t.bodySmall),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: EntranceFade(
                  index: 2,
                  child: GlassCard(
                    onTap: () => pushPage(context, const MatchHistoryScreen(pickForAnalysis: true)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const IconBadge(icon: Icons.history_rounded, gradient: AppColors.goldGradient),
                        const SizedBox(height: 12),
                        Text('All games', style: t.titleMedium),
                        Text('${games.length} saved', style: t.bodySmall),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (games.isNotEmpty) const SectionHeader('Recent games'),
          for (var i = 0; i < games.length && i < 6; i++)
            Builder(builder: (context) {
              final g = games[i];
              final a = repo.analysisFor(g.id);
              final side = g.playerSide;
              return EntranceFade(
                index: 3 + i,
                child: GlassCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  onTap: () => pushPage(context, GameAnalysisScreen(recordId: g.id)),
                  child: Row(
                    children: [
                      Icon(g.userWon == true ? Icons.emoji_events_rounded : Icons.sports_esports_rounded,
                          color: g.userWon == true ? AppColors.amber : null),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${g.white} vs ${g.black}', style: t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                            Text('${g.outcomeLabel} · ${formatDate(g.date)}', style: t.bodySmall),
                          ],
                        ),
                      ),
                      if (a != null)
                        Pill(
                          label: '${(side != null ? a.accuracyOf(side) : (a.whiteAccuracy + a.blackAccuracy) / 2).toStringAsFixed(0)}%',
                          color: AppColors.success,
                          icon: Icons.gps_fixed_rounded,
                        )
                      else
                        const Pill(label: 'Analyze', color: AppColors.cyan),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
