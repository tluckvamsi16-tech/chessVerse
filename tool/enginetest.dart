// ignore_for_file: avoid_print, curly_braces_in_flow_control_structures
import 'package:chessverse/core/engine/dart_search.dart';
void main() {
  final sw = Stopwatch()..start();
  // Mate in one
  var r = dartSearchSync('6k1/5ppp/8/8/8/8/5PPP/3R2K1 w - - 0 1', depth: 3);
  print('mate1 best=${r.bestMove} score=${r.score} ${sw.elapsedMilliseconds}ms');
  // Fork
  r = dartSearchSync('r3k3/pp3ppp/8/1N6/8/8/PPP2PPP/4K3 w - - 0 1', depth: 4);
  print('fork best=${r.bestMove} score=${r.score} ${sw.elapsedMilliseconds}ms');
  r = dartSearchSync('rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1', depth: 4, multiPv: 4, ms: 3000);
  for (final l in r.lines) print('start ${l.pv.take(4).join(' ')} ${l.score} d${l.depth}');
  print('${sw.elapsedMilliseconds}ms');
  r = dartSearchSync('r1bqkbnr/pppp1ppp/2n5/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR b KQkq - 3 3', depth: 4, ms: 3000);
  print('scholar defence best=${r.bestMove} ${r.score} ${sw.elapsedMilliseconds}ms');
  r = dartSearchSync('6k1/5ppp/8/8/8/8/5PPP/3r2K1 w - - 0 1', depth: 3);
  print('mated: ${r.bestMove} ${r.score}');
}
