import 'dart:math' as math;

String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// The local player's profile and learning progress.
class UserProfile {
  const UserProfile({
    this.name = 'Player',
    this.avatar = 0,
    this.elo = 800,
    this.peakElo = 800,
    this.eloHistory = const [800],
    this.puzzleRating = 1000,
    this.puzzlesSolved = 0,
    this.puzzlesFailed = 0,
    this.matePuzzlesSolved = 0,
    this.gamesPlayed = 0,
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.friendGames = 0,
    this.xp = 0,
    this.completed = const {},
    this.perfect = const {},
    this.quizBest = const {},
    this.activeDays = const [],
    this.achievements = const {},
    this.solvedPuzzles = const {},
    this.botWins = const {},
    this.bestAccuracy = 0,
    this.unlockedPaths = const {'beginner'},
    this.onboarded = false,
  });

  final String name;
  final int avatar;
  final int elo;
  final int peakElo;
  final List<int> eloHistory;
  final int puzzleRating;
  final int puzzlesSolved;
  final int puzzlesFailed;
  final int matePuzzlesSolved;
  final int gamesPlayed;
  final int wins;
  final int losses;
  final int draws;
  final int friendGames;
  final int xp;

  /// Completed academy refs, e.g. `lesson:tactic_forks`, `opening:ruy_lopez`.
  final Set<String> completed;
  final Set<String> perfect;
  final Map<String, int> quizBest;
  final List<String> activeDays;
  final Map<String, int> achievements; // id → unlocked epoch ms
  final Set<String> solvedPuzzles;
  final Map<String, int> botWins; // AiLevel name → wins
  final double bestAccuracy;
  final Set<String> unlockedPaths;
  final bool onboarded;

  // ── Derived values ──

  /// Level n requires 50·n·(n+1) total XP.
  int get level {
    var n = 0;
    while (50 * (n + 1) * (n + 2) <= xp) {
      n++;
    }
    return n + 1;
  }

  int get xpForCurrentLevel => 50 * (level - 1) * level;
  int get xpForNextLevel => 50 * level * (level + 1);
  double get levelProgress =>
      ((xp - xpForCurrentLevel) / math.max(1, xpForNextLevel - xpForCurrentLevel)).clamp(0, 1).toDouble();

  int get currentStreak {
    if (activeDays.isEmpty) return 0;
    final set = activeDays.toSet();
    var d = DateTime.now();
    if (!set.contains(dayKey(d))) {
      d = d.subtract(const Duration(days: 1));
      if (!set.contains(dayKey(d))) return 0;
    }
    var n = 0;
    while (set.contains(dayKey(d))) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  int get longestStreak {
    if (activeDays.isEmpty) return 0;
    final days = activeDays.map(DateTime.parse).toList()..sort();
    var best = 1, cur = 1;
    for (var i = 1; i < days.length; i++) {
      final diff = days[i].difference(days[i - 1]).inDays;
      if (diff == 1) {
        cur++;
        best = math.max(best, cur);
      } else if (diff > 1) {
        cur = 1;
      }
    }
    return best;
  }

  double get winRate => gamesPlayed == 0 ? 0 : wins / gamesPlayed;

  int completedOf(String type) => completed.where((c) => c.startsWith('$type:')).length;

  UserProfile copyWith({
    String? name,
    int? avatar,
    int? elo,
    int? peakElo,
    List<int>? eloHistory,
    int? puzzleRating,
    int? puzzlesSolved,
    int? puzzlesFailed,
    int? matePuzzlesSolved,
    int? gamesPlayed,
    int? wins,
    int? losses,
    int? draws,
    int? friendGames,
    int? xp,
    Set<String>? completed,
    Set<String>? perfect,
    Map<String, int>? quizBest,
    List<String>? activeDays,
    Map<String, int>? achievements,
    Set<String>? solvedPuzzles,
    Map<String, int>? botWins,
    double? bestAccuracy,
    Set<String>? unlockedPaths,
    bool? onboarded,
  }) =>
      UserProfile(
        name: name ?? this.name,
        avatar: avatar ?? this.avatar,
        elo: elo ?? this.elo,
        peakElo: peakElo ?? this.peakElo,
        eloHistory: eloHistory ?? this.eloHistory,
        puzzleRating: puzzleRating ?? this.puzzleRating,
        puzzlesSolved: puzzlesSolved ?? this.puzzlesSolved,
        puzzlesFailed: puzzlesFailed ?? this.puzzlesFailed,
        matePuzzlesSolved: matePuzzlesSolved ?? this.matePuzzlesSolved,
        gamesPlayed: gamesPlayed ?? this.gamesPlayed,
        wins: wins ?? this.wins,
        losses: losses ?? this.losses,
        draws: draws ?? this.draws,
        friendGames: friendGames ?? this.friendGames,
        xp: xp ?? this.xp,
        completed: completed ?? this.completed,
        perfect: perfect ?? this.perfect,
        quizBest: quizBest ?? this.quizBest,
        activeDays: activeDays ?? this.activeDays,
        achievements: achievements ?? this.achievements,
        solvedPuzzles: solvedPuzzles ?? this.solvedPuzzles,
        botWins: botWins ?? this.botWins,
        bestAccuracy: bestAccuracy ?? this.bestAccuracy,
        unlockedPaths: unlockedPaths ?? this.unlockedPaths,
        onboarded: onboarded ?? this.onboarded,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'avatar': avatar,
        'elo': elo,
        'peakElo': peakElo,
        'eloHistory': eloHistory,
        'puzzleRating': puzzleRating,
        'puzzlesSolved': puzzlesSolved,
        'puzzlesFailed': puzzlesFailed,
        'matePuzzlesSolved': matePuzzlesSolved,
        'gamesPlayed': gamesPlayed,
        'wins': wins,
        'losses': losses,
        'draws': draws,
        'friendGames': friendGames,
        'xp': xp,
        'completed': completed.toList(),
        'perfect': perfect.toList(),
        'quizBest': quizBest,
        'activeDays': activeDays,
        'achievements': achievements,
        'solvedPuzzles': solvedPuzzles.toList(),
        'botWins': botWins,
        'bestAccuracy': bestAccuracy,
        'unlockedPaths': unlockedPaths.toList(),
        'onboarded': onboarded,
      };

  factory UserProfile.fromJson(Map<String, dynamic> j) {
    Set<String> s(String k) => Set<String>.from(j[k] as List? ?? const []);
    Map<String, int> m(String k) =>
        ((j[k] as Map?) ?? const {}).map((key, v) => MapEntry(key as String, (v as num).toInt()));
    int i(String k, int d) => (j[k] as num?)?.toInt() ?? d;
    return UserProfile(
      name: j['name'] as String? ?? 'Player',
      avatar: i('avatar', 0),
      elo: i('elo', 800),
      peakElo: i('peakElo', 800),
      eloHistory: List<int>.from((j['eloHistory'] as List? ?? const [800]).map((e) => (e as num).toInt())),
      puzzleRating: i('puzzleRating', 1000),
      puzzlesSolved: i('puzzlesSolved', 0),
      puzzlesFailed: i('puzzlesFailed', 0),
      matePuzzlesSolved: i('matePuzzlesSolved', 0),
      gamesPlayed: i('gamesPlayed', 0),
      wins: i('wins', 0),
      losses: i('losses', 0),
      draws: i('draws', 0),
      friendGames: i('friendGames', 0),
      xp: i('xp', 0),
      completed: s('completed'),
      perfect: s('perfect'),
      quizBest: m('quizBest'),
      activeDays: List<String>.from(j['activeDays'] as List? ?? const []),
      achievements: m('achievements'),
      solvedPuzzles: s('solvedPuzzles'),
      botWins: m('botWins'),
      bestAccuracy: (j['bestAccuracy'] as num?)?.toDouble() ?? 0,
      unlockedPaths: s('unlockedPaths').isEmpty ? {'beginner'} : s('unlockedPaths'),
      onboarded: j['onboarded'] as bool? ?? false,
    );
  }
}
