import 'dart:async';

import 'package:flutter/foundation.dart';

import 'dart_search.dart';
import 'engine.dart';

/// A compact alpha-beta engine written in pure Dart. It is used as an
/// offline fallback whenever the native Stockfish engine is unavailable
/// (for example on unsupported platforms or while it is starting up).
class DartEngine implements ChessEngine {
  bool _cancelled = false;

  @override
  String get name => 'ChessVerse Engine';

  @override
  bool get isStockfish => false;

  @override
  Future<bool> init() async => true;

  @override
  Future<EngineResult> analyse(
    String fen, {
    int depth = 12,
    int multiPv = 1,
    int? movetimeMs,
    int skill = 20,
  }) async {
    _cancelled = false;
    // The Dart engine is much slower than Stockfish: cap the depth.
    final d = depth.clamp(1, 5);
    final args = <String, Object>{
      'fen': fen,
      'depth': d,
      'multipv': multiPv,
      'ms': movetimeMs ?? (d >= 4 ? 1500 : 800),
    };
    final out = await compute(dartSearch, args);
    if (_cancelled) return EngineResult.empty;
    return _decode(out);
  }

  EngineResult _decode(Map<String, Object?> out) {
    final lines = <EngineLine>[];
    final raw = (out['lines'] as List?) ?? const [];
    for (var i = 0; i < raw.length; i++) {
      final l = raw[i] as Map;
      final mate = l['mate'] as int?;
      lines.add(EngineLine(
        multipv: i + 1,
        depth: out['depth'] as int? ?? 1,
        score: mate != null ? EngineScore.mate(mate) : EngineScore.cp(l['cp'] as int),
        pv: List<String>.from(l['pv'] as List),
      ));
    }
    return EngineResult(bestMove: out['best'] as String?, lines: lines);
  }

  @override
  Future<void> stop() async => _cancelled = true;

  @override
  void dispose() {}
}

