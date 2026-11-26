import 'engine.dart';

/// Parses UCI "info" lines. Scores are converted to White's point of view.
class UciInfo {
  UciInfo({
    required this.depth,
    required this.multipv,
    required this.score,
    required this.pv,
  });

  final int depth;
  final int multipv;
  final EngineScore score;
  final List<String> pv;

  static UciInfo? parse(String line, {required bool whiteToMove}) {
    if (!line.startsWith('info') || !line.contains(' pv ')) return null;
    final t = line.split(RegExp(r'\s+'));
    var depth = 0, multipv = 1;
    EngineScore? score;
    final pv = <String>[];
    for (var i = 0; i < t.length; i++) {
      switch (t[i]) {
        case 'depth':
          depth = int.tryParse(t[i + 1]) ?? 0;
        case 'multipv':
          multipv = int.tryParse(t[i + 1]) ?? 1;
        case 'score':
          final kind = t[i + 1];
          final v = int.tryParse(t[i + 2]) ?? 0;
          final signed = whiteToMove ? v : -v;
          score = kind == 'mate' ? EngineScore.mate(signed) : EngineScore.cp(signed);
        case 'pv':
          pv.addAll(t.sublist(i + 1));
          i = t.length;
      }
    }
    if (score == null || pv.isEmpty) return null;
    return UciInfo(depth: depth, multipv: multipv, score: score, pv: pv);
  }

  static String? parseBestMove(String line) {
    if (!line.startsWith('bestmove')) return null;
    final t = line.split(RegExp(r'\s+'));
    if (t.length < 2 || t[1] == '(none)') return '';
    return t[1];
  }
}
