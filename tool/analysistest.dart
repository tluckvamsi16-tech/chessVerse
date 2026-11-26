// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

import 'package:chessverse/core/analysis/game_analysis.dart';
import 'package:chessverse/core/chess/chess_types.dart';
import 'package:chessverse/core/chess/game.dart';
import 'package:chessverse/core/engine/engine.dart';

void main() {
  final j = jsonDecode(File('tool/analysis_fixture.json').readAsStringSync()) as Map;
  final game = ChessGame.fromMoves(List<String>.from(j['moves'] as List));
  final evals = [
    for (final e in j['evals'] as List)
      (e as Map)['mate'] != null ? EngineScore.mate(e['mate'] as int) : EngineScore.cp(e['cp'] as int)
  ];
  final a = AnalysisBuilder(game: game, bookLines: const []).build(
    evals: evals,
    bests: List<String?>.from(j['bests'] as List),
    pvs: [for (final p in j['pvs'] as List) List<String>.from(p as List)],
    depth: 12,
    engine: 'test',
  );
  print('white acc ${a.whiteAccuracy.toStringAsFixed(1)}  black acc ${a.blackAccuracy.toStringAsFixed(1)}');
  for (final s in Side.values) {
    print('${s.label}: ${[for (final c in MoveClassNames.all) '$c=${a.moves.where((m) => m.side == s && m.cls.label == c).length}'].join(' ')} missed=${a.missed(s)}');
  }
  for (final m in a.moves.where((m) => m.cls.isError).take(5)) {
    print('${m.ply}: ${m.san} ${m.cls.label} :: ${m.comment}');
  }
  final rt = GameAnalysis.fromJson(jsonDecode(jsonEncode(a.toJson())) as Map);
  if (rt.moves.length != a.moves.length) throw 'roundtrip';
  print('suggestions: ${a.suggestions.map((s) => s.title).join(' | ')}');
}

abstract final class MoveClassNames {
  static const all = ['Brilliant', 'Best', 'Excellent', 'Good', 'Book', 'Inaccuracy', 'Mistake', 'Blunder'];
}
