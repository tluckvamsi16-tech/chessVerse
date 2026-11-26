import 'dart:math' as math;

/// Evaluation expressed from White's point of view.
class EngineScore {
  const EngineScore.cp(int this.cp) : mate = null;
  const EngineScore.mate(int this.mate) : cp = null;

  /// Centipawns (White POV), or null when [mate] is set.
  final int? cp;

  /// Moves to mate: positive = White mates, negative = Black mates.
  final int? mate;

  bool get isMate => mate != null;

  /// A single comparable number (mate mapped to ±100000).
  int get value {
    if (mate != null) {
      final m = mate!;
      if (m == 0) return 0;
      return m > 0 ? 100000 - m * 10 : -100000 - m * 10;
    }
    return cp!;
  }

  /// Value from the perspective of [white] (true) or black.
  int forWhite(bool white) => white ? value : -value;

  EngineScore get negated =>
      mate != null ? EngineScore.mate(-mate!) : EngineScore.cp(-cp!);

  /// Clamped pawn value for display and graphs (±10).
  double get pawns {
    if (mate != null) return mate! >= 0 ? 10 : -10;
    return (cp! / 100).clamp(-10.0, 10.0);
  }

  String get label {
    if (mate != null) {
      if (mate == 0) return '#';
      return mate! > 0 ? 'M${mate!}' : '-M${mate!.abs()}';
    }
    final v = cp! / 100;
    return v > 0 ? '+${v.toStringAsFixed(1)}' : v.toStringAsFixed(1);
  }

  Map<String, dynamic> toJson() => {'cp': cp, 'mate': mate};
  static EngineScore fromJson(Map m) => m['mate'] != null
      ? EngineScore.mate(m['mate'] as int)
      : EngineScore.cp((m['cp'] as int?) ?? 0);

  @override
  String toString() => label;
}

class EngineLine {
  const EngineLine({
    required this.multipv,
    required this.depth,
    required this.score,
    required this.pv,
  });

  final int multipv;
  final int depth;
  final EngineScore score;

  /// Principal variation as UCI moves.
  final List<String> pv;

  String? get move => pv.isEmpty ? null : pv.first;
}

class EngineResult {
  const EngineResult({required this.bestMove, required this.lines});

  final String? bestMove;
  final List<EngineLine> lines;

  EngineScore get score =>
      lines.isEmpty ? const EngineScore.cp(0) : lines.first.score;

  static const empty = EngineResult(bestMove: null, lines: []);
}

/// Bot difficulty levels.
enum AiLevel {
  beginner('Beginner', 800, 'Learning the moves — makes frequent mistakes.'),
  intermediate('Intermediate', 1200, 'Knows the basics, misses tactics.'),
  advanced('Advanced', 1600, 'A solid club player.'),
  expert('Expert', 2000, 'Strong tactics, few mistakes.'),
  master('Master', 2400, 'Deep calculation, punishes errors.'),
  grandmaster('Grandmaster', 2850, 'Full-strength Stockfish.');

  const AiLevel(this.label, this.elo, this.description);

  final String label;
  final int elo;
  final String description;

  /// Stockfish "Skill Level" (0–20).
  int get skill => const [0, 3, 8, 13, 17, 20][index];

  /// Search depth used for move selection.
  int get depth => const [2, 4, 7, 11, 15, 22][index];

  /// Thinking time in milliseconds.
  int get movetimeMs => const [150, 300, 500, 800, 1200, 2000][index];

  /// Number of candidate lines the humaniser picks from.
  int get candidates => const [5, 4, 3, 2, 1, 1][index];

  /// Probability of playing a purely random legal move (blunder).
  double get blunderRate => const [0.18, 0.07, 0.02, 0.0, 0.0, 0.0][index];

  /// Softmax temperature in centipawns: higher = more random among candidates.
  double get temperature => const [220.0, 130.0, 60.0, 25.0, 1.0, 1.0][index];

  /// Dart fallback engine depth.
  int get fallbackDepth => const [1, 2, 3, 4, 4, 5][index];
}

/// Common engine interface implemented by Stockfish (native) and the
/// built-in Dart fallback engine.
abstract class ChessEngine {
  String get name;
  bool get isStockfish;

  Future<bool> init();

  Future<EngineResult> analyse(
    String fen, {
    int depth = 12,
    int multiPv = 1,
    int? movetimeMs,
    int skill = 20,
  });

  Future<void> stop();

  void dispose();
}

/// Picks a move like a human of [level] from a multi-PV result.
String? humanisedPick(
  EngineResult result,
  AiLevel level,
  bool whiteToMove,
  List<String> legalUci,
  math.Random rnd,
) {
  if (legalUci.isEmpty) return null;
  if (rnd.nextDouble() < level.blunderRate) {
    return legalUci[rnd.nextInt(legalUci.length)];
  }
  final lines = result.lines.where((l) => l.move != null).toList();
  if (lines.isEmpty) return result.bestMove ?? legalUci.first;
  final n = math.min(level.candidates, lines.length);
  if (n == 1) return lines.first.move;
  final scores =
      [for (var i = 0; i < n; i++) lines[i].score.forWhite(whiteToMove).toDouble()];
  final best = scores.reduce(math.max);
  // Never throw away a forced mate, never pick moves losing > 600cp vs best
  // unless the bot is a beginner.
  final weights = <double>[];
  for (final s in scores) {
    final diff = best - s;
    if (best > 90000 && level.index >= AiLevel.intermediate.index && diff > 0) {
      weights.add(0);
      continue;
    }
    if (diff > 600 && level != AiLevel.beginner) {
      weights.add(0);
      continue;
    }
    weights.add(math.exp(-diff / level.temperature));
  }
  final total = weights.fold<double>(0, (a, b) => a + b);
  if (total <= 0) return lines.first.move;
  var r = rnd.nextDouble() * total;
  for (var i = 0; i < n; i++) {
    r -= weights[i];
    if (r <= 0) return lines[i].move;
  }
  return lines.first.move;
}
