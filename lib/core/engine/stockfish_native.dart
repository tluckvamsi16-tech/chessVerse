import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:stockfish/stockfish.dart';

import 'engine.dart';
import 'uci.dart';

/// Creates the native Stockfish engine on Android and iOS.
ChessEngine? createStockfishEngine() {
  if (kIsWeb) return null;
  if (!(Platform.isAndroid || Platform.isIOS)) return null;
  return StockfishEngine();
}

/// Wraps the bundled Stockfish binary (via the `stockfish` FFI plugin) behind
/// the [ChessEngine] interface. All commands are serialised so that only one
/// search runs at a time.
class StockfishEngine implements ChessEngine {
  Stockfish? _sf;
  StreamSubscription<String>? _sub;
  final _lines = StreamController<String>.broadcast();
  Future<void> _queue = Future.value();
  bool _ready = false;
  int _currentMultiPv = -1;

  @override
  String get name => 'Stockfish';

  @override
  bool get isStockfish => true;

  @override
  Future<bool> init() async {
    if (_ready) return true;
    try {
      final sf = Stockfish();
      _sf = sf;
      final ready = Completer<bool>();
      void listener() {
        final s = sf.state.value;
        if (s == StockfishState.ready && !ready.isCompleted) ready.complete(true);
        if ((s == StockfishState.error || s == StockfishState.disposed) &&
            !ready.isCompleted) {
          ready.complete(false);
        }
      }

      sf.state.addListener(listener);
      listener();
      final ok = await ready.future.timeout(const Duration(seconds: 12), onTimeout: () => false);
      sf.state.removeListener(listener);
      if (!ok) return false;
      _sub = sf.stdout.listen(_lines.add);
      sf.stdin = 'uci';
      await _waitFor((l) => l.startsWith('uciok'), const Duration(seconds: 8));
      sf.stdin = 'setoption name Hash value 32';
      sf.stdin = 'setoption name Threads value 1';
      sf.stdin = 'isready';
      await _waitFor((l) => l.startsWith('readyok'), const Duration(seconds: 8));
      _ready = true;
      return true;
    } catch (e) {
      debugPrint('Stockfish init failed: $e');
      return false;
    }
  }

  Future<String> _waitFor(bool Function(String) test, Duration timeout) {
    return _lines.stream.firstWhere(test).timeout(timeout);
  }

  Future<T> _serial<T>(Future<T> Function() task) {
    final result = _queue.then((_) => task());
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  void _send(String cmd) => _sf?.stdin = cmd;

  @override
  Future<EngineResult> analyse(
    String fen, {
    int depth = 12,
    int multiPv = 1,
    int? movetimeMs,
    int skill = 20,
  }) {
    return _serial(() async {
      if (!_ready) return EngineResult.empty;
      final whiteToMove = fen.split(' ').length > 1 && fen.split(' ')[1] == 'w';
      if (_currentMultiPv != multiPv) {
        _send('setoption name MultiPV value $multiPv');
        _currentMultiPv = multiPv;
      }
      _send('setoption name Skill Level value $skill');
      _send('position fen $fen');
      final lines = <int, EngineLine>{};
      final done = Completer<String?>();
      final sub = _lines.stream.listen((line) {
        final info = UciInfo.parse(line, whiteToMove: whiteToMove);
        if (info != null) {
          lines[info.multipv] = EngineLine(
            multipv: info.multipv,
            depth: info.depth,
            score: info.score,
            pv: info.pv,
          );
          return;
        }
        final bm = UciInfo.parseBestMove(line);
        if (bm != null && !done.isCompleted) done.complete(bm.isEmpty ? null : bm);
      });
      _send(movetimeMs != null
          ? 'go depth $depth movetime $movetimeMs'
          : 'go depth $depth');
      String? best;
      try {
        best = await done.future.timeout(Duration(milliseconds: (movetimeMs ?? 0) + 30000));
      } on TimeoutException {
        _send('stop');
        best = await _waitFor((l) => l.startsWith('bestmove'), const Duration(seconds: 3))
            .then(UciInfo.parseBestMove)
            .catchError((_) => null);
      } finally {
        await sub.cancel();
      }
      final sorted = lines.values.toList()..sort((a, b) => a.multipv.compareTo(b.multipv));
      return EngineResult(bestMove: best, lines: sorted);
    });
  }

  @override
  Future<void> stop() async => _send('stop');

  @override
  void dispose() {
    try {
      _sf?.dispose();
    } catch (_) {}
    _sub?.cancel();
    _ready = false;
  }
}
