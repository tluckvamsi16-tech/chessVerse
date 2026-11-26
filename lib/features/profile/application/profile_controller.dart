import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/engine/engine.dart';
import '../../../core/storage/local_store.dart';
import '../../learn/data/content_repository.dart';
import '../../learn/domain/content_models.dart';
import '../domain/achievements.dart';
import '../domain/profile.dart';

/// Queue of freshly unlocked achievements, consumed by the UI for toasts.
class AchievementEvents extends Notifier<List<Achievement>> {
  @override
  List<Achievement> build() => const [];

  void push(List<Achievement> a) => state = [...state, ...a];

  Achievement? pop() {
    if (state.isEmpty) return null;
    final first = state.first;
    state = state.sublist(1);
    return first;
  }
}

final achievementEventsProvider =
    NotifierProvider<AchievementEvents, List<Achievement>>(AchievementEvents.new);

/// Result returned when a game against the bot is recorded.
class EloUpdate {
  const EloUpdate(this.before, this.after);
  final int before;
  final int after;
  int get delta => after - before;
}

class ProfileController extends Notifier<UserProfile> {
  static const _key = 'me';

  LocalStore get _store => ref.read(localStoreProvider);

  @override
  UserProfile build() {
    final j = _store.readJson(LocalStore.profileBox, _key);
    return j == null ? const UserProfile() : UserProfile.fromJson(j);
  }

  AchievementContext _context() {
    final content = ref.read(contentProvider);
    final beginner = content.academy.where((p) => p.id == 'beginner').firstOrNull;
    return AchievementContext(
      totalGambits: content.gambitAcademy.length,
      endgameLessonIds: content.lessonsIn('endgames').map((l) => l.id).toList(),
      beginnerPathRefs: beginner?.allNodes.map((n) => n.ref).toList() ?? const [],
    );
  }

  void _commit(UserProfile next) {
    // Mark today as active.
    final today = dayKey(DateTime.now());
    if (!next.activeDays.contains(today)) {
      final days = [...next.activeDays, today];
      next = next.copyWith(activeDays: days.length > 400 ? days.sublist(days.length - 400) : days);
    }
    // Achievements.
    final ctx = _context();
    final unlocked = <Achievement>[];
    final map = Map<String, int>.of(next.achievements);
    for (final a in achievements) {
      if (map.containsKey(a.id)) continue;
      if (a.progress(next, ctx) >= 1) {
        map[a.id] = DateTime.now().millisecondsSinceEpoch;
        unlocked.add(a);
      }
    }
    if (unlocked.isNotEmpty) next = next.copyWith(achievements: map);
    state = next;
    _store.writeJson(LocalStore.profileBox, _key, next.toJson());
    if (unlocked.isNotEmpty) ref.read(achievementEventsProvider.notifier).push(unlocked);
  }

  double achievementProgress(Achievement a) => a.progress(state, _context());

  void touch() => _commit(state);

  void setName(String name) => _commit(state.copyWith(name: name.trim().isEmpty ? 'Player' : name.trim()));
  void setAvatar(int i) => _commit(state.copyWith(avatar: i));
  void setOnboarded() => _commit(state.copyWith(onboarded: true));

  void addXp(int amount) => _commit(state.copyWith(xp: state.xp + amount));

  /// Records a finished game vs the computer. [score] is 1 (win), 0.5, 0.
  EloUpdate recordBotGame({required AiLevel level, required double score, double? accuracy}) {
    final p = state;
    final expected = 1 / (1 + math.pow(10, (level.elo - p.elo) / 400));
    final k = p.gamesPlayed < 20 ? 40 : 24;
    final newElo = math.max(100, (p.elo + k * (score - expected)).round());
    final history = [...p.eloHistory, newElo];
    final botWins = Map<String, int>.of(p.botWins);
    if (score == 1) botWins[level.name] = (botWins[level.name] ?? 0) + 1;
    _commit(p.copyWith(
      elo: newElo,
      peakElo: math.max(p.peakElo, newElo),
      eloHistory: history.length > 60 ? history.sublist(history.length - 60) : history,
      gamesPlayed: p.gamesPlayed + 1,
      wins: p.wins + (score == 1 ? 1 : 0),
      losses: p.losses + (score == 0 ? 1 : 0),
      draws: p.draws + (score == 0.5 ? 1 : 0),
      botWins: botWins,
      xp: p.xp + (score == 1 ? 50 : score == 0.5 ? 25 : 10),
      bestAccuracy: accuracy != null ? math.max(p.bestAccuracy, accuracy) : p.bestAccuracy,
    ));
    return EloUpdate(p.elo, newElo);
  }

  void recordFriendGame() => _commit(state.copyWith(friendGames: state.friendGames + 1, xp: state.xp + 10));

  void recordAccuracy(double accuracy) {
    if (accuracy > state.bestAccuracy) _commit(state.copyWith(bestAccuracy: accuracy));
  }

  /// Updates the puzzle rating with an Elo formula. Returns the delta.
  int recordPuzzle(Puzzle puzzle, {required bool solved}) {
    final p = state;
    final firstTime = !p.solvedPuzzles.contains(puzzle.id);
    final expected = 1 / (1 + math.pow(10, (puzzle.rating - p.puzzleRating) / 400));
    final k = p.puzzlesSolved + p.puzzlesFailed < 30 ? 32 : 20;
    final delta = (k * ((solved ? 1 : 0) - expected)).round();
    final isMate = puzzle.category.startsWith('mate') || puzzle.category == 'backRank';
    _commit(p.copyWith(
      puzzleRating: math.max(100, p.puzzleRating + delta),
      puzzlesSolved: p.puzzlesSolved + (solved ? 1 : 0),
      puzzlesFailed: p.puzzlesFailed + (solved ? 0 : 1),
      matePuzzlesSolved: p.matePuzzlesSolved + (solved && isMate ? 1 : 0),
      solvedPuzzles: solved ? {...p.solvedPuzzles, puzzle.id} : p.solvedPuzzles,
      xp: p.xp + (solved ? (firstTime ? 8 : 3) : 0),
    ));
    return delta;
  }

  /// Marks an academy node / lesson / course as completed.
  void complete(String ref, {required int xp, bool perfect = false, int? quizScore}) {
    final p = state;
    final already = p.completed.contains(ref);
    final quiz = Map<String, int>.of(p.quizBest);
    if (quizScore != null) quiz[ref] = math.max(quiz[ref] ?? 0, quizScore);
    _commit(p.copyWith(
      completed: {...p.completed, ref},
      perfect: perfect ? {...p.perfect, ref} : p.perfect,
      quizBest: quiz,
      xp: p.xp + (already ? (xp / 4).round() : xp) + (perfect && !already ? 10 : 0),
    ));
  }

  void unlockPath(String id) => _commit(state.copyWith(unlockedPaths: {...state.unlockedPaths, id}));

  Future<void> resetAll() async {
    await _store.clearAll();
    state = const UserProfile();
  }
}

final profileProvider = NotifierProvider<ProfileController, UserProfile>(ProfileController.new);
