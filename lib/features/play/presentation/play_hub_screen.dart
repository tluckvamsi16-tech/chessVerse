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
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
        children: [
          EntranceFade(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hello, ${profile.name}', style: t.bodyMedium?.copyWith(color: t.bodyMedium?.color?.withValues(alpha: 0.7))),
                      ShaderMask(
                        shaderCallback: (r) => AppColors.brandGradient.createShader(r),
                        child: Text('ChessVerse', style: t.headlineMedium?.copyWith(color: Colors.white)),
                      ),
                    ],
                  ),
                ),
                _StreakChip(streak: profile.currentStreak),
              ],
            ),
          ),
          const SizedBox(height: 16),
          EntranceFade(
            index: 1,
            child: GlassCard(
              padding: EdgeInsets.zero,
              onTap: () => pushPage(context, const ComputerSetupScreen()),
              gradient: LinearGradient(
                colors: [AppColors.primary.withValues(alpha: 0.85), AppColors.cyan.withValues(alpha: 0.7)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -18,
                    bottom: -18,
                    child: Opacity(
                      opacity: 0.35,
                      child: Transform.rotate(
                        angle: -0.2,
                        child: const MiniBoard(fen: 'r1bqkbnr/pppp1ppp/2n5/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R b KQkq - 3 3', size: 150),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Pill(label: 'STOCKFISH · OFFLINE', color: Colors.white, icon: Icons.memory_rounded),
                        const SizedBox(height: 14),
                        Text('Play vs Computer', style: t.headlineSmall?.copyWith(color: Colors.white)),
                        const SizedBox(height: 4),
                        Text('Six levels from Beginner to Grandmaster,\nwith hints, threats and post-game analysis.',
                            style: t.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.9))),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.play_arrow_rounded, color: AppColors.primaryDeep),
                              SizedBox(width: 6),
                              Text('Start a game', style: TextStyle(color: AppColors.primaryDeep, fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          EntranceFade(
            index: 2,
            child: Row(
              children: [
                Expanded(
                  child: _ModeTile(
                    icon: Icons.people_alt_rounded,
                    title: 'Play with Friend',
                    subtitle: 'Pass & play on one phone',
                    gradient: AppColors.warmGradient,
                    onTap: () => pushPage(context, const FriendSetupScreen()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ModeTile(
                    icon: Icons.extension_rounded,
                    title: 'Practice',
                    subtitle: 'Mates, tactics, endgames',
                    gradient: AppColors.greenGradient,
                    onTap: () => pushPage(context, const PracticeScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          EntranceFade(
            index: 3,
            child: GlassCard(
              onTap: () => pushPage(context, const MatchHistoryScreen()),
              child: Row(
                children: [
                  const IconBadge(icon: Icons.history_rounded, gradient: AppColors.goldGradient),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Match History', style: t.titleMedium),
                        Text('${games.length} saved game${games.length == 1 ? '' : 's'}', style: t.bodySmall),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          const SectionHeader('Your stats', subtitle: 'Local rating — everything stays on your device'),
          EntranceFade(
            index: 4,
            child: Row(
              children: [
                _StatCard(label: 'Elo', value: '${profile.elo}', icon: Icons.trending_up_rounded, color: AppColors.primary),
                const SizedBox(width: 10),
                _StatCard(label: 'Puzzles', value: '${profile.puzzleRating}', icon: Icons.extension_rounded, color: AppColors.success),
                const SizedBox(width: 10),
                _StatCard(label: 'Wins', value: '${profile.wins}', icon: Icons.emoji_events_rounded, color: AppColors.amber),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StreakChip extends StatelessWidget {
  const _StreakChip({required this.streak});
  final int streak;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: streak > 0 ? AppColors.warmGradient : null,
        color: streak > 0 ? null : Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.local_fire_department_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 4),
          Text('$streak', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
        ],
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({required this.icon, required this.title, required this.subtitle, required this.gradient, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final Gradient gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return GlassCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(icon: icon, gradient: gradient),
          const SizedBox(height: 14),
          Text(title, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(subtitle, style: t.bodySmall, maxLines: 2),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon, required this.color});
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Expanded(
      child: GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 8),
            FittedBox(child: Text(value, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800))),
            Text(label, style: t.bodySmall),
          ],
        ),
      ),
    );
  }
}
