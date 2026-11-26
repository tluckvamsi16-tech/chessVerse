import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../chess/chess_types.dart';
import '../chess/position.dart';
import 'dart_engine.dart';
import 'engine.dart';
import 'stockfish_factory.dart';

/// Description of what the opponent threatens in a position.
class ThreatInfo {
  const ThreatInfo({required this.move, required this.san, required this.description, required this.gain});

  final Move move;
  final String san;
  final String description;

  /// Expected gain for the threatening side in centipawns (100000 = mate).
  final int gain;
}

class HintInfo {
  const HintInfo({required this.move, required this.san, required this.score, required this.line});

  final Move move;
  final String san;
  final EngineScore score;
  final List<String> line; // SAN
}

/// Application-level façade over the chess engines: Stockfish when the
/// native library is present, otherwise the built-in Dart engine.
class EngineService {
  EngineService();

  final ChessEngine _fallback = DartEngine();
  ChessEngine? _stockfish;
  Future<void>? _initFuture;
  bool _stockfishOk = false;
  final _rnd = math.Random();

  bool get usingStockfish => _stockfishOk;
  String get engineName => _stockfishOk ? 'Stockfish (local)' : 'ChessVerse Engine (offline)';

  ChessEngine get _engine => _stockfishOk ? _stockfish! : _fallback;

  Future<void> ensureReady() => _initFuture ??= _init();

  Future<void> _init() async {
    final sf = createStockfishEngine();
    if (sf == null) return;
    _stockfish = sf;
    try {
      _stockfishOk = await sf.init();
    } catch (e) {
      debugPrint('Stockfish unavailable: $e');
      _stockfishOk = false;
    }
  }

  Future<EngineResult> analyse(
    String fen, {
    int depth = 14,
    int multiPv = 1,
    int? movetimeMs,
  }) async {
    await ensureReady();
    return _engine.analyse(fen, depth: depth, multiPv: multiPv, movetimeMs: movetimeMs);
  }

  /// Chooses a move for a bot of [level].
  Future<Move?> pickMove(Position pos, AiLevel level) async {
    await ensureReady();
    final legal = pos.legalMoves;
    if (legal.isEmpty) return null;
    final multi = level.candidates;
    final EngineResult res;
    if (_stockfishOk) {
      res = await _stockfish!.analyse(
        pos.fen,
        depth: level.depth,
        multiPv: multi,
        movetimeMs: level.movetimeMs,
        skill: level.skill,
      );
    } else {
      res = await _fallback.analyse(
        pos.fen,
        depth: level.fallbackDepth,
        multiPv: multi,
        movetimeMs: level.movetimeMs * 3,
      );
    }
    final uci = humanisedPick(
      res,
      level,
      pos.turn == Side.white,
      legal.map((m) => m.uci).toList(),
      _rnd,
    );
    final mv = uci == null ? null : pos.parseUci(uci);
    return mv ?? legal[_rnd.nextInt(legal.length)];
  }

  Future<HintInfo?> hint(Position pos, {int depth = 14}) async {
    final res = await analyse(pos.fen, depth: depth, movetimeMs: 1500);
    final uci = res.bestMove ?? res.lines.firstOrNull?.move;
    if (uci == null) return null;
    final mv = pos.parseUci(uci);
    if (mv == null) return null;
    return HintInfo(
      move: mv,
      san: pos.san(mv),
      score: res.score,
      line: pvToSan(pos, res.lines.firstOrNull?.pv ?? [uci], max: 6),
    );
  }

  /// Detects what the opponent would do if it were their move ("null move").
  Future<ThreatInfo?> threat(Position pos) async {
    final nullPos = pos.nullMove();
    if (nullPos == null) return null; // in check: the threat is obvious
    final them = nullPos.turn;
    final white = them == Side.white;
    final current = await analyse(pos.fen, depth: 10, movetimeMs: 600);
    final res = await analyse(nullPos.fen, depth: 10, movetimeMs: 600);
    final uci = res.bestMove ?? res.lines.firstOrNull?.move;
    if (uci == null) return null;
    final mv = nullPos.parseUci(uci);
    if (mv == null) return null;
    final gain = res.score.forWhite(white) - current.score.forWhite(white);
    final san = nullPos.san(mv);
    final after = nullPos.play(mv);
    String description;
    if (after.isCheckmate || (res.score.isMate && res.score.forWhite(white) > 0 && (res.score.mate!.abs() <= 2))) {
      description = after.isCheckmate
          ? '$san would be checkmate!'
          : '$san starts a mating attack.';
    } else if (nullPos.isCapture(mv)) {
      final cap = nullPos.capturedKind(mv);
      description = '$san would win your ${PieceKind.name(cap)}.';
    } else if (after.inCheck) {
      description = '$san gives a dangerous check.';
    } else {
      description = '$san is the move your opponent wants to play.';
    }
    if (gain < 120 && !after.isCheckmate) {
      return ThreatInfo(
        move: mv,
        san: san,
        description: 'No immediate threat. Your opponent would like to play $san.',
        gain: gain,
      );
    }
    return ThreatInfo(move: mv, san: san, description: description, gain: gain);
  }

  void dispose() {
    _stockfish?.dispose();
    _fallback.dispose();
  }
}

/// Converts a UCI principal variation to SAN, stopping at illegal moves.
List<String> pvToSan(Position start, List<String> pv, {int max = 10}) {
  final out = <String>[];
  var p = start;
  for (final u in pv.take(max)) {
    final m = p.parseUci(u);
    if (m == null) break;
    out.add(p.san(m));
    p = p.play(m);
  }
  return out;
}

final engineServiceProvider = Provider<EngineService>((ref) {
  final s = EngineService();
  unawaited(s.ensureReady());
  ref.onDispose(s.dispose);
  return s;
});
