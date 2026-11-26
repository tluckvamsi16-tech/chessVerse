import 'chess_types.dart';
import 'position.dart';

/// A record of one played move.
class PlayedMove {
  const PlayedMove({
    required this.move,
    required this.san,
    required this.before,
    required this.after,
  });

  final Move move;
  final String san;
  final Position before;
  final Position after;

  Side get side => before.turn;
  bool get isCapture => before.isCapture(move);
  bool get isCheck => after.inCheck;
}

/// Mutable game state built on top of immutable [Position]s.
class ChessGame {
  ChessGame({Position? start}) : startPosition = start ?? Position.initial {
    _positions.add(startPosition);
  }

  factory ChessGame.fromFen(String fen) =>
      ChessGame(start: Position.fromFen(fen));

  /// Replays a list of SAN or UCI moves from [start]. Stops at the first
  /// illegal move.
  factory ChessGame.fromMoves(Iterable<String> moves, {String? startFen}) {
    final g = ChessGame(
        start: startFen != null ? Position.fromFen(startFen) : null);
    for (final m in moves) {
      if (!g.playText(m)) break;
    }
    return g;
  }

  final Position startPosition;
  final List<Position> _positions = [];
  final List<PlayedMove> _moves = [];

  GameStatus _forcedStatus = GameStatus.ongoing;
  Side? _forcedWinner;

  Position get position => _positions.last;
  List<PlayedMove> get moves => List.unmodifiable(_moves);
  List<Position> get positions => List.unmodifiable(_positions);
  int get ply => _moves.length;
  Side get turn => position.turn;
  PlayedMove? get lastMove => _moves.isEmpty ? null : _moves.last;
  List<String> get sanMoves => _moves.map((m) => m.san).toList();
  List<String> get uciMoves => _moves.map((m) => m.move.uci).toList();

  bool play(Move m) {
    if (isOver) return false;
    final pos = position;
    if (!pos.isLegal(m)) return false;
    final san = pos.san(m);
    final next = pos.play(m);
    _positions.add(next);
    _moves.add(PlayedMove(move: m, san: san, before: pos, after: next));
    return true;
  }

  bool playText(String text) {
    final m = position.parseAny(text);
    if (m == null) return false;
    return play(m);
  }

  PlayedMove? undo() {
    if (_moves.isEmpty) return null;
    _forcedStatus = GameStatus.ongoing;
    _forcedWinner = null;
    _positions.removeLast();
    return _moves.removeLast();
  }

  void resign(Side loser) {
    _forcedStatus = GameStatus.resignation;
    _forcedWinner = loser.opposite;
  }

  void timeout(Side loser) {
    // Timeout vs insufficient material is a draw.
    final winnerHasMaterial = _hasMatingMaterial(loser.opposite);
    _forcedStatus = winnerHasMaterial ? GameStatus.timeout : GameStatus.drawAgreed;
    _forcedWinner = winnerHasMaterial ? loser.opposite : null;
  }

  void agreeDraw() {
    _forcedStatus = GameStatus.drawAgreed;
    _forcedWinner = null;
  }

  bool _hasMatingMaterial(Side side) {
    var minors = 0;
    for (final p in position.board) {
      if (p == 0 || Piece.sideOf(p) != side) continue;
      final k = Piece.kindOf(p);
      if (k == PieceKind.pawn || k == PieceKind.rook || k == PieceKind.queen) {
        return true;
      }
      if (k == PieceKind.knight || k == PieceKind.bishop) minors++;
    }
    return minors >= 2;
  }

  int get _repetitions {
    final key = position.repetitionKey;
    var n = 0;
    for (final p in _positions) {
      if (p.repetitionKey == key) n++;
    }
    return n;
  }

  GameStatus get status {
    if (_forcedStatus != GameStatus.ongoing) return _forcedStatus;
    final p = position;
    if (p.legalMoves.isEmpty) {
      return p.inCheck ? GameStatus.checkmate : GameStatus.stalemate;
    }
    if (p.isInsufficientMaterial) return GameStatus.insufficientMaterial;
    if (p.halfmove >= 100) return GameStatus.fiftyMoveRule;
    if (_repetitions >= 3) return GameStatus.threefoldRepetition;
    return GameStatus.ongoing;
  }

  bool get isOver => status != GameStatus.ongoing;

  /// Winner, or null for a draw / ongoing game.
  Side? get winner {
    final s = status;
    if (s == GameStatus.checkmate) return position.turn.opposite;
    if (s == GameStatus.resignation || s == GameStatus.timeout) {
      return _forcedWinner;
    }
    return null;
  }

  String get resultString {
    if (!isOver) return '*';
    final w = winner;
    if (w == null) return '1/2-1/2';
    return w == Side.white ? '1-0' : '0-1';
  }

  /// PGN movetext (with move numbers).
  String movetext() {
    final sb = StringBuffer();
    var num = startPosition.fullmove;
    var side = startPosition.turn;
    for (var i = 0; i < _moves.length; i++) {
      if (side == Side.white) {
        sb.write('$num. ');
      } else if (i == 0) {
        sb.write('$num... ');
      }
      sb.write('${_moves[i].san} ');
      if (side == Side.black) num++;
      side = side.opposite;
    }
    return sb.toString().trim();
  }

  String toPgn({Map<String, String> headers = const {}}) {
    final h = <String, String>{
      'Event': 'ChessVerse game',
      'Site': 'ChessVerse (offline)',
      'Result': resultString,
      ...headers,
    };
    if (startPosition.fen != Position.startFen) {
      h['SetUp'] = '1';
      h['FEN'] = startPosition.fen;
    }
    final sb = StringBuffer();
    h.forEach((k, v) => sb.writeln('[$k "${v.replaceAll('"', "'")}"]'));
    sb.writeln();
    sb.write('${movetext()} $resultString');
    return sb.toString();
  }
}

/// Minimal PGN parser: headers + main line SAN moves (comments, NAGs and
/// variations are ignored).
class PgnParser {
  static Map<String, String> headers(String pgn) {
    final res = <String, String>{};
    for (final m in RegExp(r'\[(\w+)\s+"([^"]*)"\]').allMatches(pgn)) {
      res[m.group(1)!] = m.group(2)!;
    }
    return res;
  }

  static List<String> mainLine(String pgn) {
    var text = pgn.replaceAll(RegExp(r'\[[^\]]*\]'), ' ');
    text = text.replaceAll(RegExp(r'\{[^}]*\}'), ' ');
    text = text.replaceAll(RegExp(r';[^\n]*'), ' ');
    // Remove nested variations.
    var prev = '';
    while (prev != text) {
      prev = text;
      text = text.replaceAll(RegExp(r'\([^()]*\)'), ' ');
    }
    text = text.replaceAll(RegExp(r'\$\d+'), ' ');
    final tokens = text.split(RegExp(r'\s+'));
    final res = <String>[];
    for (var t in tokens) {
      t = t.trim();
      if (t.isEmpty) continue;
      t = t.replaceFirst(RegExp(r'^\d+\.(\.\.)?'), '');
      if (t.isEmpty) continue;
      if (const ['1-0', '0-1', '1/2-1/2', '*'].contains(t)) continue;
      if (RegExp(r'^\d+\.*$').hasMatch(t)) continue;
      res.add(t);
    }
    return res;
  }

  static ChessGame? parse(String pgn) {
    final h = headers(pgn);
    try {
      final start = h['FEN'] != null ? Position.fromFen(h['FEN']!) : null;
      final g = ChessGame(start: start);
      for (final san in mainLine(pgn)) {
        if (!g.playText(san)) break;
      }
      return g;
    } catch (_) {
      return null;
    }
  }
}
