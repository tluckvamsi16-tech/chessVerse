import 'dart:math' as math;

import 'package:chessverse/core/analysis/move_classifier.dart';
import 'package:chessverse/core/engine/dart_search.dart';
import 'package:chessverse/core/engine/engine.dart';
import 'package:chessverse/core/engine/uci.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Dart fallback engine finds a back-rank mate', () {
    final r = dartSearchSync('6k1/5ppp/8/8/8/8/5PPP/3R2K1 w - - 0 1', depth: 3);
    expect(r.bestMove, 'd1d8');
    expect(r.score.isMate, isTrue);
  });

  test('Dart fallback engine wins material with a fork', () {
    final r = dartSearchSync('r3k3/pp3ppp/8/1N6/8/8/PPP2PPP/4K3 w - - 0 1', depth: 4);
    expect(r.bestMove, 'b5c7');
  });

  test('UCI info parsing converts to White POV', () {
    final info = UciInfo.parse('info depth 12 multipv 1 score cp 35 nodes 1 pv e7e5 g1f3', whiteToMove: false)!;
    expect(info.score.cp, -35);
    expect(info.pv, ['e7e5', 'g1f3']);
    expect(UciInfo.parseBestMove('bestmove e2e4 ponder e7e5'), 'e2e4');
  });

  test('win percentage and accuracy', () {
    expect(winPercent(const EngineScore.cp(0)), closeTo(50, 0.01));
    expect(winPercent(const EngineScore.mate(3)), 100);
    expect(moveAccuracy(60, 60), closeTo(100, 0.5));
    expect(moveAccuracy(80, 20), lessThan(20));
  });

  test('move classification thresholds', () {
    MoveClass c(double loss) => classify(
          loss: loss,
          isBestMove: false,
          sacrifice: false,
          winBefore: 60,
          winAfter: 60 - loss,
          isBook: false,
        );
    expect(c(0.2), MoveClass.best);
    expect(c(3), MoveClass.good);
    expect(c(7), MoveClass.inaccuracy);
    expect(c(12), MoveClass.mistake);
    expect(c(30), MoveClass.blunder);
  });

  test('humanised pick never ignores mate for strong levels', () {
    const res = EngineResult(bestMove: 'd1d8', lines: [
      EngineLine(multipv: 1, depth: 10, score: EngineScore.mate(1), pv: ['d1d8']),
      EngineLine(multipv: 2, depth: 10, score: EngineScore.cp(300), pv: ['h2h3']),
    ]);
    expect(humanisedPick(res, AiLevel.master, true, const ['d1d8', 'h2h3'], _FixedRandom()), 'd1d8');
  });
}

class _FixedRandom implements math.Random {
  @override
  bool nextBool() => false;
  @override
  double nextDouble() => 0.99;
  @override
  int nextInt(int max) => 0;
}
