import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chess/chess_types.dart';
import '../../../core/chess/position.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/nav.dart';
import '../../../core/widgets/board/chess_board.dart';
import '../../../core/widgets/glass.dart';
import '../../analyze/presentation/game_analysis_screen.dart';
import '../data/game_repository.dart';
import '../domain/game_record.dart';

class MatchHistoryScreen extends ConsumerStatefulWidget {
  const MatchHistoryScreen({super.key, this.pickForAnalysis = false});

  final bool pickForAnalysis;

  @override
  ConsumerState<MatchHistoryScreen> createState() => _MatchHistoryScreenState();
}

class _MatchHistoryScreenState extends ConsumerState<MatchHistoryScreen> {
  GameMode? _filter;

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(gamesProvider);
    final games = _filter == null ? all : all.where((g) => g.mode == _filter).toList();
    Future<void> deleteAll() async {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Delete all saved games?'),
          content: Text('This removes ${all.length} game${all.length == 1 ? '' : 's'} and their analyses to free up storage. '
              'Your rating, stats and achievements are kept.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete all')),
          ],
        ),
      );
      if (ok != true) return;
      final n = await ref.read(gameRepositoryProvider).deleteAll();
      ref.invalidate(gamesProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Deleted $n game${n == 1 ? '' : 's'}')));
      }
    }

    return AppScaffold(
      title: widget.pickForAnalysis ? 'Choose a game' : 'Match History',
      actions: [
        if (all.isNotEmpty)
          IconButton(tooltip: 'Delete all games', onPressed: deleteAll, icon: const Icon(Icons.delete_sweep_rounded)),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final f in [null, GameMode.computer, GameMode.friend])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(switch (f) {
                        null => 'All (${all.length})',
                        GameMode.computer => 'vs Computer',
                        GameMode.friend => 'vs Friend',
                      }),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: games.isEmpty
                ? const EmptyState(
                    icon: Icons.history_rounded,
                    title: 'No games yet',
                    message: 'Finished games are saved here automatically so you can replay and analyze them.',
                  )
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                        child: Row(
                          children: [
                            const Icon(Icons.swipe_left_rounded, size: 16),
                            const SizedBox(width: 6),
                            Text('Swipe a game left to delete it', style: Theme.of(context).textTheme.labelSmall),
                          ],
                        ),
                      ),
                      Expanded(child: _list(games)),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _list(List<GameRecord> games) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      itemCount: games.length,
      itemBuilder: (context, i) => EntranceFade(
        index: i,
        child: _GameTile(
          record: games[i],
          onDelete: () async {
            await ref.read(gameRepositoryProvider).delete(games[i].id);
            ref.invalidate(gamesProvider);
          },
        ),
      ),
    );
  }
}

class _GameTile extends StatelessWidget {
  const _GameTile({required this.record, required this.onDelete});

  final GameRecord record;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final g = record.toGame();
    final won = record.userWon;
    final color = record.result == '1/2-1/2'
        ? AppColors.blue
        : (won == null ? AppColors.amber : (won ? AppColors.success : AppColors.danger));
    return Dismissible(
      key: ValueKey(record.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(Icons.delete_rounded, color: AppColors.danger),
      ),
      confirmDismiss: (_) async => await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Delete game?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
          ],
        ),
      ),
      onDismissed: (_) => onDelete(),
      child: GlassCard(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        onTap: () => pushPage(context, GameAnalysisScreen(recordId: record.id)),
        child: Row(
          children: [
            MiniBoard(
              fen: g.position.fen.isEmpty ? Position.startFen : g.position.fen,
              size: 72,
              orientation: record.playerSide ?? g.startPosition.turn,
              lastMove: g.lastMove?.move,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(record.mode == GameMode.computer ? Icons.memory_rounded : Icons.people_alt_rounded, size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text('${record.white} vs ${record.black}',
                            style: t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('${record.status.label} · ${(g.ply + 1) ~/ 2} moves', style: t.bodySmall),
                  Text(formatDate(record.date), style: t.labelSmall?.copyWith(color: t.labelSmall?.color?.withValues(alpha: 0.6))),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Pill(label: record.outcomeLabel, color: color),
                if (record.eloChange != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    record.eloChange! >= 0 ? '+${record.eloChange}' : '${record.eloChange}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: record.eloChange! >= 0 ? AppColors.success : AppColors.danger,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
