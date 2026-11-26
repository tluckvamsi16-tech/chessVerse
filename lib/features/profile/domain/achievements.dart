import 'package:flutter/material.dart';

import 'profile.dart';

class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.progress,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  /// Progress in [0, 1]; 1 means unlocked.
  final double Function(UserProfile p, AchievementContext c) progress;
}

/// Extra facts needed by some achievements.
class AchievementContext {
  const AchievementContext({
    required this.totalGambits,
    required this.endgameLessonIds,
    required this.beginnerPathRefs,
  });

  final int totalGambits;
  final List<String> endgameLessonIds;
  final List<String> beginnerPathRefs;
}

double _ratio(num v, num target) => (v / target).clamp(0, 1).toDouble();

final List<Achievement> achievements = [
  Achievement(
    id: 'first_win',
    title: 'First Win',
    description: 'Win your first game against the computer.',
    icon: Icons.emoji_events_rounded,
    color: const Color(0xFFFBBF24),
    progress: (p, _) => _ratio(p.wins, 1),
  ),
  Achievement(
    id: 'ten_wins',
    title: 'On a Roll',
    description: 'Win 10 games against the computer.',
    icon: Icons.local_fire_department_rounded,
    color: const Color(0xFFFB923C),
    progress: (p, _) => _ratio(p.wins, 10),
  ),
  Achievement(
    id: 'hundred_wins',
    title: '100 Wins',
    description: 'Win 100 games against the computer.',
    icon: Icons.military_tech_rounded,
    color: const Color(0xFFF59E0B),
    progress: (p, _) => _ratio(p.wins, 100),
  ),
  Achievement(
    id: 'giant_slayer',
    title: 'Giant Slayer',
    description: 'Beat the Master or Grandmaster bot.',
    icon: Icons.bolt_rounded,
    color: const Color(0xFFF472B6),
    progress: (p, _) => _ratio((p.botWins['master'] ?? 0) + (p.botWins['grandmaster'] ?? 0), 1),
  ),
  Achievement(
    id: 'first_lesson',
    title: 'Eager Student',
    description: 'Complete your first lesson.',
    icon: Icons.school_rounded,
    color: const Color(0xFF60A5FA),
    progress: (p, _) => _ratio(p.completed.length, 1),
  ),
  Achievement(
    id: 'perfectionist',
    title: 'Perfectionist',
    description: 'Finish 5 lessons without a single mistake.',
    icon: Icons.verified_rounded,
    color: const Color(0xFF34D399),
    progress: (p, _) => _ratio(p.perfect.length, 5),
  ),
  Achievement(
    id: 'tactical_genius',
    title: 'Tactical Genius',
    description: 'Solve 100 puzzles.',
    icon: Icons.psychology_rounded,
    color: const Color(0xFFA78BFA),
    progress: (p, _) => _ratio(p.puzzlesSolved, 100),
  ),
  Achievement(
    id: 'checkmate_artist',
    title: 'Checkmate Artist',
    description: 'Solve 50 checkmate puzzles.',
    icon: Icons.flag_rounded,
    color: const Color(0xFFEF4444),
    progress: (p, _) => _ratio(p.matePuzzlesSolved, 50),
  ),
  Achievement(
    id: 'puzzles_1000',
    title: '1000 Puzzles Solved',
    description: 'Solve 1000 puzzles. Unstoppable!',
    icon: Icons.all_inclusive_rounded,
    color: const Color(0xFF22D3EE),
    progress: (p, _) => _ratio(p.puzzlesSolved, 1000),
  ),
  Achievement(
    id: 'gambit_master',
    title: 'Gambit Master',
    description: 'Complete every course in the Gambit Academy.',
    icon: Icons.whatshot_rounded,
    color: const Color(0xFFFF6B6B),
    progress: (p, c) => _ratio(p.completedOf('gambit'), c.totalGambits),
  ),
  Achievement(
    id: 'opening_scholar',
    title: 'Opening Scholar',
    description: 'Complete 10 openings in the Opening Academy.',
    icon: Icons.menu_book_rounded,
    color: const Color(0xFF7C5CFF),
    progress: (p, _) => _ratio(p.completedOf('opening'), 10),
  ),
  Achievement(
    id: 'endgame_expert',
    title: 'Endgame Expert',
    description: 'Complete every endgame lesson.',
    icon: Icons.hourglass_bottom_rounded,
    color: const Color(0xFF10B981),
    progress: (p, c) => _ratio(c.endgameLessonIds.where((id) => p.completed.contains('lesson:$id')).length,
        c.endgameLessonIds.isEmpty ? 1 : c.endgameLessonIds.length),
  ),
  Achievement(
    id: 'beginner_graduate',
    title: 'Graduate',
    description: 'Finish the whole Beginner Path.',
    icon: Icons.workspace_premium_rounded,
    color: const Color(0xFF34D399),
    progress: (p, c) => _ratio(c.beginnerPathRefs.where(p.completed.contains).length,
        c.beginnerPathRefs.isEmpty ? 1 : c.beginnerPathRefs.length),
  ),
  Achievement(
    id: 'streak_7',
    title: '7 Day Streak',
    description: 'Train on 7 days in a row.',
    icon: Icons.local_fire_department_outlined,
    color: const Color(0xFFFB923C),
    progress: (p, _) => _ratio(p.longestStreak, 7),
  ),
  Achievement(
    id: 'streak_30',
    title: '30 Day Streak',
    description: 'Train on 30 days in a row.',
    icon: Icons.calendar_month_rounded,
    color: const Color(0xFFF97316),
    progress: (p, _) => _ratio(p.longestStreak, 30),
  ),
  Achievement(
    id: 'sharpshooter',
    title: 'Sharpshooter',
    description: 'Play a game with 90%+ accuracy.',
    icon: Icons.gps_fixed_rounded,
    color: const Color(0xFF38BDF8),
    progress: (p, _) => _ratio(p.bestAccuracy, 90),
  ),
  Achievement(
    id: 'good_company',
    title: 'Good Company',
    description: 'Play 5 pass-and-play games with a friend.',
    icon: Icons.people_alt_rounded,
    color: const Color(0xFFEC4899),
    progress: (p, _) => _ratio(p.friendGames, 5),
  ),
  Achievement(
    id: 'rated_1200',
    title: 'Club Player',
    description: 'Reach a local Elo of 1200.',
    icon: Icons.trending_up_rounded,
    color: const Color(0xFF84CC16),
    progress: (p, _) => _ratio(p.peakElo - 800, 400),
  ),
];
