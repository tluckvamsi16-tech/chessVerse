import '../chess/chess_types.dart';
import '../chess/game.dart';
import '../chess/position.dart';
import '../engine/engine.dart';
import 'move_classifier.dart';

/// Per-move analysis result.
class MoveAnalysis {
  MoveAnalysis({
    required this.ply,
    required this.san,
    required this.uci,
    required this.side,
    required this.evalBefore,
    required this.evalAfter,
    required this.bestUci,
    required this.bestSan,
    required this.bestLine,
    required this.winBefore,
    required this.winAfter,
    required this.accuracy,
    required this.cls,
    required this.missedWin,
    required this.missedMate,
    required this.comment,
    required this.phase,
  });

  final int ply;
  final String san;
  final String uci;
  final Side side;
  final EngineScore evalBefore; // White POV
  final EngineScore evalAfter; // White POV
  final String? bestUci;
  final String? bestSan;
  final List<String> bestLine; // SAN
  final double winBefore; // mover POV
  final double winAfter; // mover POV
  final double accuracy;
  final MoveClass cls;
  final bool missedWin;
  final bool missedMate;
  final String comment;
  final GamePhase phase;

  double get loss => (winBefore - winAfter).clamp(0, 100).toDouble();
  bool get isMissedOpportunity => missedWin || missedMate;

  Map<String, dynamic> toJson() => {
        'ply': ply,
        'san': san,
        'uci': uci,
        'side': side.index,
        'eb': evalBefore.toJson(),
        'ea': evalAfter.toJson(),
        'bu': bestUci,
        'bs': bestSan,
        'bl': bestLine,
        'wb': winBefore,
        'wa': winAfter,
        'acc': accuracy,
        'cls': cls.index,
        'mw': missedWin,
        'mm': missedMate,
        'c': comment,
        'ph': phase.index,
      };

  static MoveAnalysis fromJson(Map m) => MoveAnalysis(
        ply: m['ply'] as int,
        san: m['san'] as String,
        uci: m['uci'] as String,
        side: Side.values[m['side'] as int],
        evalBefore: EngineScore.fromJson(m['eb'] as Map),
        evalAfter: EngineScore.fromJson(m['ea'] as Map),
        bestUci: m['bu'] as String?,
        bestSan: m['bs'] as String?,
        bestLine: List<String>.from((m['bl'] as List?) ?? const []),
        winBefore: (m['wb'] as num).toDouble(),
        winAfter: (m['wa'] as num).toDouble(),
        accuracy: (m['acc'] as num).toDouble(),
        cls: MoveClass.values[m['cls'] as int],
        missedWin: m['mw'] as bool? ?? false,
        missedMate: m['mm'] as bool? ?? false,
        comment: m['c'] as String? ?? '',
        phase: GamePhase.values[(m['ph'] as int?) ?? 1],
      );
}

class Suggestion {
  const Suggestion({required this.title, required this.body, this.lessonRef, this.icon = 'lightbulb'});

  final String title;
  final String body;

  /// Optional academy reference such as `lesson:tactic_forks`.
  final String? lessonRef;
  final String icon;

  Map<String, dynamic> toJson() => {'t': title, 'b': body, 'r': lessonRef, 'i': icon};
  static Suggestion fromJson(Map m) => Suggestion(
        title: m['t'] as String,
        body: m['b'] as String,
        lessonRef: m['r'] as String?,
        icon: m['i'] as String? ?? 'lightbulb',
      );
}

class GameAnalysis {
  GameAnalysis({
    required this.moves,
    required this.evals,
    required this.whiteAccuracy,
    required this.blackAccuracy,
    required this.suggestions,
    required this.depth,
    required this.engine,
  });

  final List<MoveAnalysis> moves;

  /// Evaluation (White POV) of every position, index 0 = start.
  final List<EngineScore> evals;
  final double whiteAccuracy;
  final double blackAccuracy;
  final List<Suggestion> suggestions;
  final int depth;
  final String engine;

  int count(Side side, MoveClass c) => moves.where((m) => m.side == side && m.cls == c).length;
  int missed(Side side) => moves.where((m) => m.side == side && m.isMissedOpportunity).length;
  double accuracyOf(Side s) => s == Side.white ? whiteAccuracy : blackAccuracy;

  Map<String, dynamic> toJson() => {
        'moves': moves.map((m) => m.toJson()).toList(),
        'evals': evals.map((e) => e.toJson()).toList(),
        'wa': whiteAccuracy,
        'ba': blackAccuracy,
        'sug': suggestions.map((s) => s.toJson()).toList(),
        'depth': depth,
        'engine': engine,
      };

  static GameAnalysis fromJson(Map m) => GameAnalysis(
        moves: [for (final x in (m['moves'] as List)) MoveAnalysis.fromJson(x as Map)],
        evals: [for (final x in (m['evals'] as List)) EngineScore.fromJson(x as Map)],
        whiteAccuracy: (m['wa'] as num).toDouble(),
        blackAccuracy: (m['ba'] as num).toDouble(),
        suggestions: [for (final x in (m['sug'] as List? ?? const [])) Suggestion.fromJson(x as Map)],
        depth: m['depth'] as int? ?? 0,
        engine: m['engine'] as String? ?? '',
      );
}

/// Pure analysis builder: given engine evaluations for every position of a
/// game, classifies moves and produces the full report.
class AnalysisBuilder {
  AnalysisBuilder({required this.game, required this.bookLines});

  final ChessGame game;

  /// Known opening lines in UCI, used to tag "book" moves.
  final List<List<String>> bookLines;

  bool _isBook(int ply) {
    if (ply >= 20) return false;
    final played = game.uciMoves.take(ply + 1).toList();
    for (final line in bookLines) {
      if (line.length < played.length) continue;
      var ok = true;
      for (var i = 0; i < played.length; i++) {
        if (line[i] != played[i]) {
          ok = false;
          break;
        }
      }
      if (ok) return true;
    }
    return false;
  }

  /// [evals] has one entry per position (moves + 1), [bests] the engine's
  /// best move (UCI) in each position and [pvs] its principal variation.
  GameAnalysis build({
    required List<EngineScore> evals,
    required List<String?> bests,
    required List<List<String>> pvs,
    required int depth,
    required String engine,
  }) {
    final played = game.moves;
    final out = <MoveAnalysis>[];
    final accW = <double>[], accB = <double>[];
    for (var i = 0; i < played.length; i++) {
      final pm = played[i];
      final mover = pm.side;
      final white = mover == Side.white;
      final before = evals[i];
      final after = evals[i + 1];
      double pov(EngineScore s) => white ? winPercent(s) : 100 - winPercent(s);
      final wb = pov(before);
      final wa = pov(after);
      final loss = (wb - wa).clamp(0, 100).toDouble();
      final bestUci = bests[i];
      final isBest = bestUci != null && bestUci == pm.move.uci;
      final sacrifice = isSacrifice(pm.before, pm.move);
      final cls = classify(
        loss: loss,
        isBestMove: isBest,
        sacrifice: sacrifice,
        winBefore: wb,
        winAfter: wa,
        isBook: _isBook(i),
      );
      final acc = moveAccuracy(wb, wa);
      (white ? accW : accB).add(acc);
      final bestMoveObj = bestUci == null ? null : pm.before.parseUci(bestUci);
      final bestSan = bestMoveObj == null ? null : pm.before.san(bestMoveObj);
      final bestLine = _pvSan(pm.before, pvs[i]);
      final beforeMate = before.isMate && (white ? before.mate! > 0 : before.mate! < 0);
      final afterMate = after.isMate && (white ? after.mate! > 0 : after.mate! < 0);
      final missedMate = beforeMate && !afterMate && !pm.after.isCheckmate;
      final missedWin = !missedMate && wb >= 70 && wa < 58 && loss >= 10;
      out.add(MoveAnalysis(
        ply: i,
        san: pm.san,
        uci: pm.move.uci,
        side: mover,
        evalBefore: before,
        evalAfter: after,
        bestUci: bestUci,
        bestSan: bestSan,
        bestLine: bestLine,
        winBefore: wb,
        winAfter: wa,
        accuracy: acc,
        cls: cls,
        missedWin: missedWin,
        missedMate: missedMate,
        comment: _comment(pm, cls, before, after, bestSan, bestLine,
            missedWin, missedMate, i + 1 < bests.length ? bests[i + 1] : null),
        phase: phaseOf(pm.before, i),
      ));
    }
    return GameAnalysis(
      moves: out,
      evals: evals,
      whiteAccuracy: aggregateAccuracy(accW),
      blackAccuracy: aggregateAccuracy(accB),
      suggestions: _suggestions(out),
      depth: depth,
      engine: engine,
    );
  }

  List<String> _pvSan(Position p, List<String> pv) {
    final res = <String>[];
    var pos = p;
    for (final u in pv.take(6)) {
      final m = pos.parseUci(u);
      if (m == null) break;
      res.add(pos.san(m));
      pos = pos.play(m);
    }
    return res;
  }

  String _comment(
    PlayedMove pm,
    MoveClass cls,
    EngineScore before,
    EngineScore after,
    String? bestSan,
    List<String> bestLine,
    bool missedWin,
    bool missedMate,
    String? replyUci,
  ) {
    if (pm.after.isCheckmate) return 'Checkmate! A perfect finish.';
    final sb = StringBuffer();
    switch (cls) {
      case MoveClass.brilliant:
        sb.write('Brilliant! A sound sacrifice — the engine confirms it is the strongest continuation.');
      case MoveClass.best:
        sb.write('The best move in the position.');
      case MoveClass.excellent:
        sb.write('Excellent — almost as good as the top engine choice.');
      case MoveClass.good:
        sb.write('A good, solid move.');
      case MoveClass.book:
        sb.write('A known opening move (book).');
      case MoveClass.inaccuracy:
        sb.write('Inaccuracy. There was a more precise move.');
      case MoveClass.mistake:
        sb.write('Mistake. This gives away a significant part of your advantage.');
      case MoveClass.blunder:
        sb.write('Blunder! This seriously damages your position.');
    }
    if (cls.isError) {
      // Explain the opponent's punishing reply.
      final reply = replyUci == null ? null : pm.after.parseUci(replyUci);
      if (reply != null) {
        final rs = pm.after.san(reply);
        final cap = pm.after.capturedKind(reply);
        final mateNext = after.isMate &&
            ((pm.side == Side.white && after.mate! < 0) || (pm.side == Side.black && after.mate! > 0));
        if (mateNext) {
          sb.write(' It allows a forced mate in ${after.mate!.abs()}, starting with $rs.');
        } else if (cap != 0) {
          sb.write(' It allows $rs, winning a ${PieceKind.name(cap)}.');
        } else {
          sb.write(' Your opponent can answer with $rs.');
        }
      }
      if (bestSan != null) {
        sb.write(' Best was $bestSan');
        if (bestLine.length > 1) sb.write(' (${bestLine.take(4).join(' ')})');
        sb.write('.');
      }
    }
    if (missedMate) sb.write(' You missed a forced checkmate!');
    if (missedWin) sb.write(' You missed a winning opportunity here.');
    return sb.toString();
  }

  List<Suggestion> _suggestions(List<MoveAnalysis> moves) {
    final res = <Suggestion>[];
    // Suggestions focus on the side that made more errors (usually the user).
    for (final side in Side.values) {
      final mine = moves.where((m) => m.side == side).toList();
      if (mine.isEmpty) continue;
      final blunders = mine.where((m) => m.cls == MoveClass.blunder).length;
      final missed = mine.where((m) => m.isMissedOpportunity).length;
      final openingErrors =
          mine.where((m) => m.phase == GamePhase.opening && m.cls.isError).length;
      final endErrors = mine.where((m) => m.phase == GamePhase.endgame && m.cls.isError).length;
      final mateMissed = mine.any((m) => m.missedMate);
      final name = side.label;
      if (blunders >= 2) {
        res.add(Suggestion(
          title: '$name: blunder check',
          body: '$blunders blunders. Before every move, scan your opponent\'s checks, captures and threats. Use the Threat button while practising.',
          lessonRef: 'lesson:tactic_double',
          icon: 'shield',
        ));
      }
      if (mateMissed) {
        res.add(Suggestion(
          title: '$name: look for mate',
          body: 'A forced checkmate was missed. Train mating patterns until you see them instantly.',
          lessonRef: 'lesson:end_mates',
          icon: 'flag',
        ));
      } else if (missed > 0) {
        res.add(Suggestion(
          title: '$name: missed opportunities',
          body: '$missed winning chance(s) slipped away. Practise forks and pins to spot tactics faster.',
          lessonRef: 'lesson:tactic_forks',
          icon: 'target',
        ));
      }
      if (openingErrors >= 2) {
        res.add(Suggestion(
          title: '$name: opening phase',
          body: 'Several errors in the first moves. Review opening principles: centre, development, castle early.',
          lessonRef: 'lesson:opening_principles',
          icon: 'book',
        ));
      }
      if (endErrors >= 2) {
        res.add(Suggestion(
          title: '$name: endgame technique',
          body: 'The endgame cost you. Study King & Pawn endgames and the opposition.',
          lessonRef: 'lesson:end_kp',
          icon: 'pawn',
        ));
      }
    }
    if (res.isEmpty) {
      res.add(const Suggestion(
        title: 'Clean game!',
        body: 'Very few errors. Challenge a stronger bot or try a new opening from the Academy.',
        icon: 'trophy',
      ));
    }
    return res;
  }
}
