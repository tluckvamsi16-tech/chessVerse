import '../chess/chess_types.dart';
import '../chess/position.dart';
import 'engine.dart';

// ─────────────────────────── Search ───────────────────────────

const int _inf = 1000000;
const int _mate = 100000;

// Piece-square tables (rank 8 first, from White's perspective).
const List<int> _pstPawn = [
  0, 0, 0, 0, 0, 0, 0, 0,
  50, 50, 50, 50, 50, 50, 50, 50,
  10, 10, 20, 30, 30, 20, 10, 10,
  5, 5, 10, 25, 25, 10, 5, 5,
  0, 0, 0, 20, 20, 0, 0, 0,
  5, -5, -10, 0, 0, -10, -5, 5,
  5, 10, 10, -20, -20, 10, 10, 5,
  0, 0, 0, 0, 0, 0, 0, 0,
];
const List<int> _pstKnight = [
  -50, -40, -30, -30, -30, -30, -40, -50,
  -40, -20, 0, 0, 0, 0, -20, -40,
  -30, 0, 10, 15, 15, 10, 0, -30,
  -30, 5, 15, 20, 20, 15, 5, -30,
  -30, 0, 15, 20, 20, 15, 0, -30,
  -30, 5, 10, 15, 15, 10, 5, -30,
  -40, -20, 0, 5, 5, 0, -20, -40,
  -50, -40, -30, -30, -30, -30, -40, -50,
];
const List<int> _pstBishop = [
  -20, -10, -10, -10, -10, -10, -10, -20,
  -10, 0, 0, 0, 0, 0, 0, -10,
  -10, 0, 5, 10, 10, 5, 0, -10,
  -10, 5, 5, 10, 10, 5, 5, -10,
  -10, 0, 10, 10, 10, 10, 0, -10,
  -10, 10, 10, 10, 10, 10, 10, -10,
  -10, 5, 0, 0, 0, 0, 5, -10,
  -20, -10, -10, -10, -10, -10, -10, -20,
];
const List<int> _pstRook = [
  0, 0, 0, 0, 0, 0, 0, 0,
  5, 10, 10, 10, 10, 10, 10, 5,
  -5, 0, 0, 0, 0, 0, 0, -5,
  -5, 0, 0, 0, 0, 0, 0, -5,
  -5, 0, 0, 0, 0, 0, 0, -5,
  -5, 0, 0, 0, 0, 0, 0, -5,
  -5, 0, 0, 0, 0, 0, 0, -5,
  0, 0, 0, 5, 5, 0, 0, 0,
];
const List<int> _pstQueen = [
  -20, -10, -10, -5, -5, -10, -10, -20,
  -10, 0, 0, 0, 0, 0, 0, -10,
  -10, 0, 5, 5, 5, 5, 0, -10,
  -5, 0, 5, 5, 5, 5, 0, -5,
  0, 0, 5, 5, 5, 5, 0, -5,
  -10, 5, 5, 5, 5, 5, 0, -10,
  -10, 0, 5, 0, 0, 0, 0, -10,
  -20, -10, -10, -5, -5, -10, -10, -20,
];
const List<int> _pstKingMid = [
  -30, -40, -40, -50, -50, -40, -40, -30,
  -30, -40, -40, -50, -50, -40, -40, -30,
  -30, -40, -40, -50, -50, -40, -40, -30,
  -30, -40, -40, -50, -50, -40, -40, -30,
  -20, -30, -30, -40, -40, -30, -30, -20,
  -10, -20, -20, -20, -20, -20, -20, -10,
  20, 20, 0, 0, 0, 0, 20, 20,
  20, 30, 10, 0, 0, 10, 30, 20,
];
const List<int> _pstKingEnd = [
  -50, -40, -30, -20, -20, -30, -40, -50,
  -30, -20, -10, 0, 0, -10, -20, -30,
  -30, -10, 20, 30, 30, 20, -10, -30,
  -30, -10, 30, 40, 40, 30, -10, -30,
  -30, -10, 30, 40, 40, 30, -10, -30,
  -30, -10, 20, 30, 30, 20, -10, -30,
  -30, -30, 0, 0, 0, 0, -30, -30,
  -50, -30, -30, -30, -30, -30, -30, -50,
];
const List<int> _value = [0, 100, 320, 330, 500, 900, 0];

/// Static evaluation from the side-to-move's perspective.
int evaluate(Position p) {
  var score = 0;
  var nonPawn = 0;
  for (final pc in p.board) {
    final k = Piece.kindOf(pc);
    if (k != PieceKind.pawn && k != PieceKind.king) nonPawn += _value[k];
  }
  final endgame = nonPawn <= 2600;
  for (var s = 0; s < 64; s++) {
    final pc = p.board[s];
    if (pc == 0) continue;
    final k = Piece.kindOf(pc);
    final white = Piece.isWhite(pc);
    final idx = white ? (7 - Sq.rank(s)) * 8 + Sq.file(s) : Sq.rank(s) * 8 + Sq.file(s);
    var v = _value[k];
    switch (k) {
      case PieceKind.pawn:
        v += _pstPawn[idx];
      case PieceKind.knight:
        v += _pstKnight[idx];
      case PieceKind.bishop:
        v += _pstBishop[idx];
      case PieceKind.rook:
        v += _pstRook[idx];
      case PieceKind.queen:
        v += _pstQueen[idx];
      case PieceKind.king:
        v += endgame ? _pstKingEnd[idx] : _pstKingMid[idx];
    }
    score += white ? v : -v;
  }
  return p.turn == Side.white ? score : -score;
}

class _Searcher {
  _Searcher(this.deadline);

  final Stopwatch clock = Stopwatch()..start();
  final int deadline;
  bool timeUp = false;
  int nodes = 0;
  final List<List<Move?>> killers = List.generate(64, (_) => [null, null]);
  final Map<int, int> history = {};

  bool _checkTime() {
    if ((nodes & 1023) == 0 && clock.elapsedMilliseconds > deadline) {
      timeUp = true;
    }
    return timeUp;
  }

  List<Move> order(Position p, List<Move> moves, int ply, Move? pvMove) {
    int scoreOf(Move m) {
      if (pvMove != null && m == pvMove) return 1 << 30;
      var s = 0;
      final cap = p.capturedKind(m);
      if (cap != 0) {
        s += 1000000 + _value[cap] * 10 - _value[Piece.kindOf(p.board[m.from])];
      }
      if (m.promotion == PieceKind.queen) s += 900000;
      if (ply < 64) {
        if (killers[ply][0] == m) s += 500000;
        if (killers[ply][1] == m) s += 400000;
      }
      s += history[m.hashCode] ?? 0;
      return s;
    }

    final scored = [for (final m in moves) (m, scoreOf(m))];
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    return [for (final e in scored) e.$1];
  }

  int quiesce(Position p, int alpha, int beta, int ply, int qdepth) {
    nodes++;
    if (_checkTime()) return 0;
    final standPat = evaluate(p);
    if (standPat >= beta) return beta;
    if (standPat > alpha) alpha = standPat;
    if (qdepth <= 0) return alpha;
    final caps = p.legalMoves
        .where((m) => p.capturedKind(m) != 0 || m.promotion == PieceKind.queen)
        .toList();
    for (final m in order(p, caps, 63, null)) {
      final score = -quiesce(p.play(m), -beta, -alpha, ply + 1, qdepth - 1);
      if (timeUp) return 0;
      if (score >= beta) return beta;
      if (score > alpha) alpha = score;
    }
    return alpha;
  }

  /// Returns score and fills [pvOut] with the principal variation.
  int negamax(Position p, int depth, int alpha, int beta, int ply, List<Move> pvOut) {
    nodes++;
    if (_checkTime()) return 0;
    final moves = p.legalMoves;
    if (moves.isEmpty) return p.inCheck ? -_mate + ply : 0;
    if (p.isInsufficientMaterial || p.halfmove >= 100) return 0;
    final inCheck = p.inCheck;
    if (depth <= 0 && !inCheck) return quiesce(p, alpha, beta, ply, 6);
    if (depth <= 0) depth = 1;

    var best = -_inf;
    Move? bestMove;
    final childPv = <Move>[];
    for (final m in order(p, moves, ply, pvOut.isNotEmpty ? pvOut.first : null)) {
      childPv.clear();
      final score = -negamax(p.play(m), depth - 1, -beta, -alpha, ply + 1, childPv);
      if (timeUp) return 0;
      if (score > best) {
        best = score;
        bestMove = m;
        pvOut
          ..clear()
          ..add(m)
          ..addAll(childPv);
      }
      if (score > alpha) alpha = score;
      if (alpha >= beta) {
        if (p.capturedKind(m) == 0 && ply < 64) {
          killers[ply][1] = killers[ply][0];
          killers[ply][0] = m;
          history[m.hashCode] = (history[m.hashCode] ?? 0) + depth * depth;
        }
        break;
      }
    }
    if (bestMove == null) return alpha;
    return best;
  }
}

/// Top-level search entry point (runs inside an isolate via [compute]).
Map<String, Object?> dartSearch(Map<String, Object> args) {
  final pos = Position.fromFen(args['fen'] as String);
  final maxDepth = args['depth'] as int;
  final multipv = (args['multipv'] as int).clamp(1, 8);
  final ms = args['ms'] as int;
  final legal = pos.legalMoves;
  if (legal.isEmpty) {
    return {'best': null, 'depth': 0, 'lines': <Object>[]};
  }
  final s = _Searcher(ms);
  final white = pos.turn == Side.white;
  List<(Move, int, List<Move>)> rootScores = [
    for (final m in legal) (m, 0, <Move>[m])
  ];
  var completedDepth = 0;
  for (var depth = 1; depth <= maxDepth; depth++) {
    final next = <(Move, int, List<Move>)>[];
    var alpha = -_inf;
    final ordered = rootScores.map((e) => e.$1).toList();
    for (final m in ordered) {
      final pv = <Move>[];
      // Full window for the first `multipv` moves so their scores are exact.
      final window = next.length < multipv ? -_inf : alpha;
      final score = -s.negamax(pos.play(m), depth - 1, -_inf, -window, 1, pv);
      if (s.timeUp) break;
      next.add((m, score, [m, ...pv]));
      if (score > alpha) alpha = score;
    }
    if (s.timeUp && next.isEmpty) break;
    // Merge partially searched iteration with previous scores.
    final seen = next.map((e) => e.$1).toSet();
    for (final e in rootScores) {
      if (!seen.contains(e.$1)) next.add((e.$1, -_inf + 1, e.$3));
    }
    next.sort((a, b) => b.$2.compareTo(a.$2));
    rootScores = next;
    if (!s.timeUp) completedDepth = depth;
    if (s.timeUp) break;
    if (rootScores.first.$2 > _mate - 100) break; // found a mate
  }

  final lines = <Map<String, Object?>>[];
  for (var i = 0; i < rootScores.length && lines.length < multipv; i++) {
    final e = rootScores[i];
    if (e.$2 <= -_inf + 1) continue;
    var sc = e.$2;
    int? mate;
    if (sc.abs() > _mate - 1000) {
      final plies = _mate - sc.abs();
      final moves = (plies + 1) ~/ 2;
      mate = sc > 0 ? moves : -moves;
    }
    // Convert side-to-move score to White POV.
    if (!white) {
      sc = -sc;
      if (mate != null) mate = -mate;
    }
    lines.add({
      'cp': sc,
      'mate': mate,
      'pv': e.$3.map((m) => m.uci).toList(),
    });
  }
  return {
    'best': rootScores.first.$1.uci,
    'depth': completedDepth == 0 ? 1 : completedDepth,
    'lines': lines,
  };
}

/// Runs [dartSearch] synchronously — handy for tests.
EngineResult dartSearchSync(String fen, {int depth = 3, int multiPv = 1, int ms = 5000}) {
  final out = dartSearch({'fen': fen, 'depth': depth, 'multipv': multiPv, 'ms': ms});
  final raw = out['lines'] as List;
  return EngineResult(
    bestMove: out['best'] as String?,
    lines: [
      for (var i = 0; i < raw.length; i++)
        EngineLine(
          multipv: i + 1,
          depth: out['depth'] as int,
          score: (raw[i] as Map)['mate'] != null
              ? EngineScore.mate((raw[i] as Map)['mate'] as int)
              : EngineScore.cp((raw[i] as Map)['cp'] as int),
          pv: List<String>.from((raw[i] as Map)['pv'] as List),
        ),
    ],
  );
}
