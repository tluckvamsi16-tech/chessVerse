import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/nav.dart';
import '../../../core/widgets/board/chess_board.dart';
import '../../../core/widgets/glass.dart';
import '../../practice/presentation/practice_screen.dart';
import '../../profile/application/profile_controller.dart';
import '../data/game_repository.dart';
import 'computer_setup_screen.dart';
import 'friend_setup_screen.dart';
import 'match_history_screen.dart';

class PlayHubScreen extends ConsumerWidget {
  const PlayHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final games = ref.watch(gamesProvider);
    final t = Theme.of(context).textTheme;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
        children: [
          EntranceFade(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Good to see you, ${profile.name}', style: t.bodySmall),
                      const SizedBox(height: 2),
                      Text('ChessVerse', style: t.headlineMedium),
                    ],
                  ),
                ),
                _Chip(icon: Icons.local_fire_department_rounded, label: '${profile.currentStreak}', color: AppColors.orange),
                const SizedBox(width: 8),
                _Chip(icon: Icons.trending_up_rounded, label: '${profile.elo}', color: AppColors.primary),
              ],
            ),
          ),
          const SizedBox(height: 24),
          EntranceFade(
            index: 1,
            child: GlassCard(
              padding: EdgeInsets.zero,
              onTap: () => pushPage(context, const ComputerSetupScreen()),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  children: [
                    Positioned(
                      right: -30,
                      top: -10,
                      bottom: -10,
                      child: Opacity(
                        opacity: 0.9,
                        child: Transform.rotate(
                          angle: -0.12,
                          child: const MiniBoard(
                            fen: 'r1bqkbnr/pppp1ppp/2n5/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R b KQkq - 3 3',
                            size: 168,
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [AppColors.surfaceDark, AppColors.surfaceDark.withValues(alpha: 0.92), AppColors.surfaceDark.withValues(alpha: 0)],
                            stops: const [0, 0.5, 0.85],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('PLAY VS COMPUTER',
                              style: t.labelSmall?.copyWith(color: AppColors.primary, letterSpacing: 1.6, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 10),
                          Text('Challenge\nStockfish', style: t.headlineSmall?.copyWith(color: Colors.white, height: 1.15)),
                          const SizedBox(height: 8),
                          Text('Six levels · coach mode · analysis',
                              style: t.bodySmall?.copyWith(color: AppColors.textMutedDark)),
                          const SizedBox(height: 18),
                          IgnorePointer(
                            child: GradientButton(
                              label: 'Start a game',
                              icon: Icons.play_arrow_rounded,
                              expand: false,
                              height: 46,
                              onPressed: () {},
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
          const SizedBox(height: 14),
          EntranceFade(
            index: 2,
            child: _ActionRow(
              icon: Icons.people_alt_rounded,
              title: 'Play with a friend',
              subtitle: 'Pass & play on one phone',
              onTap: () => pushPage(context, const FriendSetupScreen()),
            ),
          ),
          const SizedBox(height: 10),
          EntranceFade(
            index: 3,
            child: _ActionRow(
              icon: Icons.extension_rounded,
              title: 'Practice positions',
              subtitle: 'Mates, tactics and endgames',
              onTap: () => pushPage(context, const PracticeScreen()),
            ),
          ),
          const SizedBox(height: 10),
          EntranceFade(
            index: 4,
            child: _ActionRow(
              icon: Icons.history_rounded,
              title: 'Match history',
              subtitle: games.isEmpty ? 'No games yet' : '${games.length} saved game${games.length == 1 ? '' : 's'}',
              onTap: () => pushPage(context, const MatchHistoryScreen()),
            ),
          ),
          const SectionHeader('Your stats'),
          EntranceFade(
            index: 5,
            child: GlassCard(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Row(
                children: [
                  _Stat(value: '${profile.elo}', label: 'Rating'),
                  _Divider(),
                  _Stat(value: '${profile.puzzleRating}', label: 'Puzzles'),
                  _Divider(),
                  _Stat(value: '${profile.wins}', label: 'Wins'),
                  _Divider(),
                  _Stat(value: 'Lv ${profile.level}', label: 'Level'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label, required this.color});
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: isDark(context) ? 0.05 : 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.icon, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          IconBadge(icon: icon, size: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.titleMedium),
                Text(subtitle, style: t.bodySmall),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: t.bodySmall?.color),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          FittedBox(child: Text(value, style: t.titleLarge)),
          const SizedBox(height: 2),
          Text(label, style: t.labelSmall),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 28, color: Colors.white.withValues(alpha: 0.07));
}
