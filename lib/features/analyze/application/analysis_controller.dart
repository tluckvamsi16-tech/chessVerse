import 'package:flutter/foundation.dart';

import '../../../core/analysis/game_analysis.dart';
import '../../../core/chess/chess_types.dart';
import '../../../core/chess/game.dart';
import '../../../core/engine/engine.dart';
import '../../../core/engine/engine_service.dart';

/// Runs a full-game engine analysis with progress reporting.
class AnalysisController extends ChangeNotifier {
  AnalysisController({
    required this.engine,
    required this.game,
    required this.bookLines,
    required this.depth,
    this.cached,
    this.onComplete,
  }) {
    if (cached != null) {
      result = cached;
      progress = 1;
    }
  }

  final EngineService engine;
  final ChessGame game;
  final List<List<String>> bookLines;
  final int depth;
  final GameAnalysis? cached;
  final ValueChanged<GameAnalysis>? onComplete;

  GameAnalysis? result;
  double progress = 0;
  bool running = false;
  String? error;
  bool _cancelled = false;

  Future<void> run() async {
    if (running || result != null) return;
    running = true;
    notifyListeners();
    try {
      await engine.ensureReady();
      final positions = game.positions;
      final evals = <EngineScore>[];
      final bests = <String?>[];
      final pvs = <List<String>>[];
      // Stockfish is fast; the Dart fallback gets a shallower search.
      final d = engine.usingStockfish ? depth : 3;
      for (var i = 0; i < positions.length; i++) {
        if (_cancelled) return;
        final p = positions[i];
        if (p.isCheckmate) {
          // Side to move is mated.
          evals.add(EngineScore.cp(p.turn == Side.white ? -10000 : 10000));
          bests.add(null);
          pvs.add(const []);
        } else if (p.legalMoves.isEmpty || p.isInsufficientMaterial) {
          evals.add(const EngineScore.cp(0));
          bests.add(null);
          pvs.add(const []);
        } else {
          final r = await engine.analyse(p.fen, depth: d, movetimeMs: engine.usingStockfish ? null : 900);
          evals.add(r.score);
          bests.add(r.bestMove ?? r.lines.firstOrNull?.move);
          pvs.add(r.lines.firstOrNull?.pv ?? const []);
        }
        progress = (i + 1) / positions.length;
        notifyListeners();
      }
      result = AnalysisBuilder(game: game, bookLines: bookLines).build(
        evals: evals,
        bests: bests,
        pvs: pvs,
        depth: d,
        engine: engine.engineName,
      );
      onComplete?.call(result!);
    } catch (e) {
      error = e.toString();
    } finally {
      running = false;
      if (!_cancelled) notifyListeners();
    }
  }

  void cancel() => _cancelled = true;

  @override
  void dispose() {
    _cancelled = true;
    super.dispose();
  }
}
