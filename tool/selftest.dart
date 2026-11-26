// ignore_for_file: avoid_print, curly_braces_in_flow_control_structures
// Pure-Dart self tests for the chess core (run: dart run tool/selftest.dart)
import 'dart:convert';
import 'dart:io';
import 'package:chessverse/core/chess/chess_types.dart';
import 'package:chessverse/core/chess/position.dart';
import 'package:chessverse/core/chess/game.dart';

void check(bool c, String msg) {
  if (!c) {
    stderr.writeln('FAIL: $msg');
    exitCode = 1;
  }
}

void main() {
  final sw = Stopwatch()..start();
  final perfts = {
    Position.startFen: [20, 400, 8902, 197281],
    'r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1': [48, 2039, 97862],
    '8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1': [14, 191, 2812, 43238],
    'r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1': [6, 264, 9467],
    'rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8': [44, 1486, 62379],
  };
  perfts.forEach((fen, counts) {
    final p = Position.fromFen(fen);
    for (var d = 1; d <= counts.length; d++) {
      final n = p.perft(d);
      check(n == counts[d - 1], 'perft $fen depth $d = $n, expected ${counts[d - 1]}');
    }
  });
  print('perft ok in ${sw.elapsedMilliseconds}ms');

  final games = jsonDecode(File('tool/random_games.json').readAsStringSync()) as List;
  var plies = 0;
  for (final g in games) {
    final game = ChessGame();
    for (final m in (g as List)) {
      final mv = game.position.parseUci(m['uci'] as String)!;
      final san = game.position.san(mv);
      check(san == m['san'], 'san $san vs ${m['san']} at ${game.position.fen}');
      check(game.position.parseSan(m['san'] as String) == mv, 'parseSan ${m['san']}');
      game.play(mv);
      check(game.position.fen == m['fen'], 'fen ${game.position.fen} vs ${m['fen']}');
      check(game.position.legalMoves.length == m['n'], 'count at ${game.position.fen}');
      check(game.position.inCheck == m['check'], 'check flag');
      plies++;
    }
  }
  print('random games ok: $plies plies');

  final pgn = PgnParser.parse('[Event "x"]\n1. e4 e5 2. Nf3 {comment} Nc6 (2... d6) 3. Bb5 a6 1-0');
  check(pgn != null && pgn.ply == 6, 'pgn parse');
  final mate = ChessGame.fromMoves(['f3', 'e5', 'g4', 'Qh4#']);
  check(mate.status == GameStatus.checkmate && mate.winner == Side.black, 'fool mate');
  check(Position.fromFen('8/8/8/8/8/8/8/K1k5 w - - 0 1').isInsufficientMaterial, 'insufficient');
  print('done in ${sw.elapsedMilliseconds}ms, exitCode=$exitCode');
}
