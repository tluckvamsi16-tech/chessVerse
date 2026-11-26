import 'dart:math' as math;

import '../chess/chess_types.dart';
import '../chess/position.dart';
import '../engine/engine.dart';

enum MoveClass {
  brilliant('Brilliant', '!!'),
  best('Best', '★'),
  excellent('Excellent', '!'),
  good('Good', ''),
  book('Book', '📖'),
  inaccuracy('Inaccuracy', '?!'),
  mistake('Mistake', '?'),
  blunder('Blunder', '??');

  const MoveClass(this.label, this.symbol);
  final String label;
  final String symbol;

  bool get isError =>
      this == MoveClass.inaccuracy || this == MoveClass.mistake || this == MoveClass.blunder;
}

enum GamePhase { opening, middlegame, endgame }

/// Lichess-style winning chances in percent (0–100) for White.
double winPercent(EngineScore s) {
  if (s.isMate) {
    final m = s.mate!;
    if (m == 0) return 50;
    return m > 0 ? 100 : 0;
  }
  final cp = s.cp!.clamp(-1500, 1500);
  return 50 + 50 * (2 / (1 + math.exp(-0.00368208 * cp)) - 1);
}

/// Accuracy of a single move given the drop in win% for the mover.
double moveAccuracy(double winBefore, double winAfter) {
  final loss = math.max(0.0, winBefore - winAfter);
  final acc = 103.1668 * math.exp(-0.04354 * loss) - 3.1669;
  return acc.clamp(0.0, 100.0);
}

/// Combines move accuracies the way modern sites do: an average of the
/// arithmetic and harmonic means, which punishes a few big blunders.
double aggregateAccuracy(List<double> accs) {
  if (accs.isEmpty) return 0;
  final mean = accs.reduce((a, b) => a + b) / accs.length;
  final harmonic = accs.length / accs.map((a) => 1 / math.max(a, 1)).reduce((a, b) => a + b);
  return ((mean + harmonic) / 2).clamp(0.0, 100.0);
}

GamePhase phaseOf(Position p, int ply) {
  var material = 0;
  for (final pc in p.board) {
    final k = Piece.kindOf(pc);
    if (k != PieceKind.pawn && k != PieceKind.king) material += PieceKind.value(k);
  }
  if (material <= 20) return GamePhase.endgame;
  if (ply < 20) return GamePhase.opening;
  return GamePhase.middlegame;
}

/// True if [m] leaves the moved piece en prise in a way that looks like a
/// real sacrifice (used to detect brilliant moves).
bool isSacrifice(Position before, Move m) {
  final piece = before.board[m.from];
  final kind = Piece.kindOf(piece);
  if (kind == PieceKind.pawn || kind == PieceKind.king) return false;
  final value = PieceKind.value(m.promotion != 0 ? m.promotion : kind);
  final captured = PieceKind.value(before.capturedKind(m));
  if (captured >= value) return false; // simple trade or winning capture
  final after = before.play(m);
  final us = before.turn;
  final attackers = after.attackersOf(m.to, us.opposite);
  if (attackers.isEmpty) return false;
  final defenders = after.attackersOf(m.to, us);
  final cheapest = attackers
      .map((s) => PieceKind.value(Piece.kindOf(after.board[s])))
      .map((v) => v == 0 ? 100 : v)
      .reduce(math.min);
  final netLoss = value - captured;
  if (cheapest < value && netLoss >= 2) return true;
  return defenders.isEmpty && netLoss >= 3;
}

MoveClass classify({
  required double loss,
  required bool isBestMove,
  required bool sacrifice,
  required double winBefore,
  required double winAfter,
  required bool isBook,
}) {
  if (isBook && loss < 4) return MoveClass.book;
  if (sacrifice && loss < 2 && winAfter >= 50 && winBefore < 97) {
    return MoveClass.brilliant;
  }
  if (isBestMove || loss < 0.5) return MoveClass.best;
  if (loss < 2) return MoveClass.excellent;
  if (loss < 5) return MoveClass.good;
  if (loss < 10) return MoveClass.inaccuracy;
  if (loss < 15) return MoveClass.mistake;
  return MoveClass.blunder;
}
