import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chess/position.dart';
import '../../../core/engine/engine_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/board_theme.dart';
import '../../../core/widgets/board/chess_board.dart';
import '../../../core/widgets/glass.dart';
import '../../play/data/game_repository.dart';
import '../../profile/application/profile_controller.dart';
import '../application/settings_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final c = ref.read(settingsProvider.notifier);
    final t = Theme.of(context).textTheme;
    final engine = ref.watch(engineServiceProvider);

    Widget group(String title, List<Widget> children) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title),
            GlassCard(padding: const EdgeInsets.symmetric(vertical: 4), child: Column(children: children)),
          ],
        );

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
        children: [
          Text('Settings', style: t.headlineMedium),
          const SectionHeader('Board preview'),
          Center(
            child: SizedBox(
              width: 260,
              child: ChessBoardView(
                position: Position.fromFen('r1bqkb1r/pppp1ppp/2n2n2/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - 4 4'),
                interactive: false,
                arrows: [BoardArrow.uci('h5f7')],
              ),
            ),
          ),
          const SectionHeader('Board theme'),
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: BoardTheme.all.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final bt = BoardTheme.all[i];
                final sel = bt.id == s.boardTheme;
                return GestureDetector(
                  onTap: () => c.update((x) => x.copyWith(boardTheme: bt.id)),
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: sel ? AppColors.primary : Colors.transparent, width: 3),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: GridView.count(
                            crossAxisCount: 4,
                            physics: const NeverScrollableScrollPhysics(),
                            children: [
                              for (var k = 0; k < 16; k++) Container(color: (k ~/ 4 + k % 4).isEven ? bt.light : bt.dark),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(bt.name, style: t.labelSmall),
                    ],
                  ),
                );
              },
            ),
          ),
          const SectionHeader('Pieces'),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: PieceSet.all.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final ps = PieceSet.all[i];
                final sel = ps.id == s.pieceSet;
                return GestureDetector(
                  onTap: () => c.update((x) => x.copyWith(pieceSet: ps.id)),
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 64,
                        height: 64,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: sel ? AppColors.primary : Colors.transparent, width: 3),
                        ),
                        child: Image.asset(ps.asset('wN')),
                      ),
                      const SizedBox(height: 4),
                      Text(ps.name, style: t.labelSmall),
                    ],
                  ),
                );
              },
            ),
          ),
          group('Appearance', [
            ListTile(
              leading: const Icon(Icons.dark_mode_rounded),
              title: const Text('Theme'),
              trailing: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode_rounded)),
                  ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode_rounded)),
                  ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.brightness_auto_rounded)),
                ],
                selected: {s.themeMode},
                onSelectionChanged: (v) => c.update((x) => x.copyWith(themeMode: v.first)),
              ),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.blur_on_rounded),
              title: const Text('Glass effects'),
              subtitle: const Text('Turn off on older phones for smoother scrolling'),
              value: s.glassEffects,
              onChanged: (v) => c.update((x) => x.copyWith(glassEffects: v)),
            ),
          ]),
          group('Board', [
            SwitchListTile(
              secondary: const Icon(Icons.abc_rounded),
              title: const Text('Show coordinates'),
              value: s.showCoordinates,
              onChanged: (v) => c.update((x) => x.copyWith(showCoordinates: v)),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.adjust_rounded),
              title: const Text('Show legal moves'),
              value: s.showLegalMoves,
              onChanged: (v) => c.update((x) => x.copyWith(showLegalMoves: v)),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.highlight_rounded),
              title: const Text('Highlight last move'),
              value: s.highlightLastMove,
              onChanged: (v) => c.update((x) => x.copyWith(highlightLastMove: v)),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.auto_awesome_rounded),
              title: const Text('Always promote to queen'),
              value: s.autoQueen,
              onChanged: (v) => c.update((x) => x.copyWith(autoQueen: v)),
            ),
            const ListTile(
              leading: Icon(Icons.auto_fix_high_rounded),
              title: Text('Capture effects'),
              subtitle: Text('Animations for captures, checkmate, castling and promotion'),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 0, label: Text('Off')),
                    ButtonSegment(value: 1, label: Text('Subtle')),
                    ButtonSegment(value: 2, label: Text('Full')),
                  ],
                  selected: {s.captureEffects},
                  onSelectionChanged: (v) => c.update((x) => x.copyWith(captureEffects: v.first)),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.animation_rounded),
              title: const Text('Piece animation'),
              subtitle: Slider(
                value: s.animationMs.toDouble(),
                min: 0,
                max: 400,
                divisions: 8,
                label: s.animationMs == 0 ? 'Off' : '${s.animationMs} ms',
                onChanged: (v) => c.update((x) => x.copyWith(animationMs: v.round())),
              ),
            ),
          ]),
          group('Feedback', [
            SwitchListTile(
              secondary: const Icon(Icons.vibration_rounded),
              title: const Text('Haptics'),
              value: s.haptics,
              onChanged: (v) => c.update((x) => x.copyWith(haptics: v)),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.volume_up_rounded),
              title: const Text('Move sounds'),
              value: s.sounds,
              onChanged: (v) => c.update((x) => x.copyWith(sounds: v)),
            ),
          ]),
          group('Pass & Play', [
            SwitchListTile(
              secondary: const Icon(Icons.swap_horiz_rounded),
              title: const Text('"Pass the phone" screen'),
              value: s.pnpHandoffScreen,
              onChanged: (v) => c.update((x) => x.copyWith(pnpHandoffScreen: v)),
            ),
          ]),
          group('Engine', [
            ListTile(
              leading: const Icon(Icons.memory_rounded),
              title: const Text('Engine'),
              subtitle: Text(engine.engineName),
            ),
            ListTile(
              leading: const Icon(Icons.speed_rounded),
              title: Text('Analysis depth: ${s.analysisDepth}'),
              subtitle: Slider(
                value: s.analysisDepth.toDouble(),
                min: 8,
                max: 22,
                divisions: 14,
                label: '${s.analysisDepth}',
                onChanged: (v) => c.update((x) => x.copyWith(analysisDepth: v.round())),
              ),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.equalizer_rounded),
              title: const Text('Evaluation bar by default'),
              value: s.showEvalBar,
              onChanged: (v) => c.update((x) => x.copyWith(showEvalBar: v)),
            ),
          ]),
          group('Data', [
            ListTile(
              leading: const Icon(Icons.delete_sweep_rounded),
              title: const Text('Delete saved games'),
              subtitle: Text('${ref.watch(gamesProvider).length} saved · frees storage, keeps your stats'),
              onTap: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete all saved games?'),
                    content: const Text('Games and their analyses are removed. Rating, stats, lessons and achievements are kept.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                    ],
                  ),
                );
                if (ok == true) {
                  final n = await ref.read(gameRepositoryProvider).deleteAll();
                  ref.invalidate(gamesProvider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Deleted $n saved games')));
                  }
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.restart_alt_rounded, color: AppColors.danger),
              title: const Text('Reset all progress'),
              subtitle: const Text('Deletes games, ratings, lessons and achievements'),
              onTap: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Reset everything?'),
                    content: const Text('This cannot be undone. All data is stored only on this device.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reset')),
                    ],
                  ),
                );
                if (ok == true) {
                  await ref.read(profileProvider.notifier).resetAll();
                  c.reset();
                  ref.invalidate(gamesProvider);
                }
              },
            ),
          ]),
          group('About', [
            ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: const Text('ChessVerse 1.0.0'),
              subtitle: const Text('100% free, offline and open source. No accounts, no ads, no cloud.'),
              onTap: () => showLicensePage(context: context, applicationName: 'ChessVerse', applicationVersion: '1.0.0'),
            ),
            const ListTile(
              leading: Icon(Icons.favorite_rounded, color: AppColors.pink),
              title: Text('Credits'),
              subtitle: Text('Stockfish (GPLv3) · Piece sets from the Lichess project contributors '
                  '(cburnett, merida — GPLv2+; chessnut — Apache 2.0; fantasy, spatial — MIT) · Poppins font (OFL)'),
            ),
          ]),
        ],
      ),
    );
  }
}
