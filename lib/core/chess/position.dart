import 'chess_types.dart';

/// An immutable chess position with full legal move generation.
class Position {
  Position._({
    required this.board,
    required this.turn,
    required this.castling,
    required this.epSquare,
    required this.halfmove,
    required this.fullmove,
  });

  /// 64 entries, index 0 = a1.
  final List<int> board;
  final Side turn;

  /// Bit flags: 1 = White O-O, 2 = White O-O-O, 4 = Black O-O, 8 = Black O-O-O.
  final int castling;

  /// Square a pawn may capture onto en passant, or -1.
  final int epSquare;
  final int halfmove;
  final int fullmove;

  static const String startFen =
      'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

  static final Position initial = Position.fromFen(startFen);

  List<Move>? _legal;

  // ───────────────────────── FEN ─────────────────────────

  factory Position.fromFen(String fen) {
    final parts = fen.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.length < 2) {
      throw const FormatException('FEN must contain at least 2 fields');
    }
    final board = List<int>.filled(64, 0);
    final rows = parts[0].split('/');
    if (rows.length != 8) throw const FormatException('FEN needs 8 ranks');
    for (var i = 0; i < 8; i++) {
      final rank = 7 - i;
      var file = 0;
      for (final ch in rows[i].split('')) {
        final n = int.tryParse(ch);
        if (n != null) {
          file += n;
        } else {
          final p = Piece.fromFenChar(ch);
          if (p == 0 || file > 7) {
            throw FormatException('Bad FEN piece "$ch"');
          }
          board[Sq.at(file, rank)] = p;
          file++;
        }
      }
      if (file != 8) throw const FormatException('FEN rank has wrong length');
    }
    final turn = parts[1] == 'b' ? Side.black : Side.white;
    var castling = 0;
    if (parts.length > 2 && parts[2] != '-') {
      if (parts[2].contains('K')) castling |= 1;
      if (parts[2].contains('Q')) castling |= 2;
      if (parts[2].contains('k')) castling |= 4;
      if (parts[2].contains('q')) castling |= 8;
    }
    final ep = parts.length > 3 && parts[3] != '-' ? Sq.parse(parts[3]) : -1;
    final half = parts.length > 4 ? int.tryParse(parts[4]) ?? 0 : 0;
    final full = parts.length > 5 ? int.tryParse(parts[5]) ?? 1 : 1;
    final pos = Position._(
      board: board,
      turn: turn,
      castling: _sanitizeCastling(board, castling),
      epSquare: ep,
      halfmove: half,
      fullmove: full,
    );
    final wk = board.indexOf(Piece.make(Side.white, PieceKind.king));
    final bk = board.indexOf(Piece.make(Side.black, PieceKind.king));
    if (wk < 0 || bk < 0) {
      throw const FormatException('Both kings are required');
    }
    return pos;
  }

  static Position? tryParse(String fen) {
    try {
      final p = Position.fromFen(fen);
      // The side not to move must not be in check.
      if (p.isAttacked(p.kingSquare(p.turn.opposite), p.turn)) return null;
      return p;
    } catch (_) {
      return null;
    }
  }

  static int _sanitizeCastling(List<int> b, int c) {
    const wk = PieceKind.king, rk = PieceKind.rook;
    if (b[4] != Piece.make(Side.white, wk)) c &= ~3;
    if (b[7] != Piece.make(Side.white, rk)) c &= ~1;
    if (b[0] != Piece.make(Side.white, rk)) c &= ~2;
    if (b[60] != Piece.make(Side.black, wk)) c &= ~12;
    if (b[63] != Piece.make(Side.black, rk)) c &= ~4;
    if (b[56] != Piece.make(Side.black, rk)) c &= ~8;
    return c;
  }

  String get boardFen {
    final sb = StringBuffer();
    for (var rank = 7; rank >= 0; rank--) {
      var empty = 0;
      for (var file = 0; file < 8; file++) {
        final p = board[Sq.at(file, rank)];
        if (p == 0) {
          empty++;
        } else {
          if (empty > 0) {
            sb.write(empty);
            empty = 0;
          }
          sb.write(Piece.fenChar(p));
        }
      }
      if (empty > 0) sb.write(empty);
      if (rank > 0) sb.write('/');
    }
    return sb.toString();
  }

  String get castlingFen {
    if (castling == 0) return '-';
    return '${castling & 1 != 0 ? 'K' : ''}${castling & 2 != 0 ? 'Q' : ''}'
        '${castling & 4 != 0 ? 'k' : ''}${castling & 8 != 0 ? 'q' : ''}';
  }

  /// En passant square only when an en passant capture is actually legal.
  int get legalEpSquare {
    if (epSquare < 0) return -1;
    for (final m in legalMoves) {
      if (m.to == epSquare &&
          Piece.kindOf(board[m.from]) == PieceKind.pawn &&
          Sq.file(m.from) != Sq.file(m.to)) {
        return epSquare;
      }
    }
    return -1;
  }

  String get fen {
    final ep = legalEpSquare;
    return '$boardFen ${turn.fenChar} $castlingFen ${ep >= 0 ? Sq.name(ep) : '-'} $halfmove $fullmove';
  }

  /// Key used for repetition detection.
  String get repetitionKey {
    final ep = legalEpSquare;
    return '$boardFen ${turn.fenChar} $castlingFen $ep';
  }

  // ───────────────────────── Queries ─────────────────────────

  int pieceAt(int sq) => board[sq];

  int kingSquare(Side side) =>
      board.indexOf(Piece.make(side, PieceKind.king));

  static const _knightD = [
    [1, 2], [2, 1], [2, -1], [1, -2], [-1, -2], [-2, -1], [-2, 1], [-1, 2]
  ];
  static const _kingD = [
    [1, 0], [1, 1], [0, 1], [-1, 1], [-1, 0], [-1, -1], [0, -1], [1, -1]
  ];
  static const _diagD = [
    [1, 1], [1, -1], [-1, 1], [-1, -1]
  ];
  static const _orthoD = [
    [1, 0], [-1, 0], [0, 1], [0, -1]
  ];

  /// Is [sq] attacked by any piece of side [by]?
  bool isAttacked(int sq, Side by) => attackersOf(sq, by, firstOnly: true).isNotEmpty;

  /// Squares of pieces of [by] that attack [sq].
  List<int> attackersOf(int sq, Side by, {bool firstOnly = false}) {
    final res = <int>[];
    final f = Sq.file(sq), r = Sq.rank(sq);
    // Pawns
    final pr = by == Side.white ? r - 1 : r + 1;
    for (final df in const [-1, 1]) {
      final ff = f + df;
      if (Sq.valid(ff, pr)) {
        final s = Sq.at(ff, pr);
        if (board[s] == Piece.make(by, PieceKind.pawn)) {
          res.add(s);
          if (firstOnly) return res;
        }
      }
    }
    for (final d in _knightD) {
      final ff = f + d[0], rr = r + d[1];
      if (Sq.valid(ff, rr)) {
        final s = Sq.at(ff, rr);
        if (board[s] == Piece.make(by, PieceKind.knight)) {
          res.add(s);
          if (firstOnly) return res;
        }
      }
    }
    for (final d in _kingD) {
      final ff = f + d[0], rr = r + d[1];
      if (Sq.valid(ff, rr)) {
        final s = Sq.at(ff, rr);
        if (board[s] == Piece.make(by, PieceKind.king)) {
          res.add(s);
          if (firstOnly) return res;
        }
      }
    }
    for (final d in _diagD) {
      var ff = f + d[0], rr = r + d[1];
      while (Sq.valid(ff, rr)) {
        final s = Sq.at(ff, rr);
        final p = board[s];
        if (p != 0) {
          if (Piece.sideOf(p) == by &&
              (Piece.kindOf(p) == PieceKind.bishop ||
                  Piece.kindOf(p) == PieceKind.queen)) {
            res.add(s);
            if (firstOnly) return res;
          }
          break;
        }
        ff += d[0];
        rr += d[1];
      }
    }
    for (final d in _orthoD) {
      var ff = f + d[0], rr = r + d[1];
      while (Sq.valid(ff, rr)) {
        final s = Sq.at(ff, rr);
        final p = board[s];
        if (p != 0) {
          if (Piece.sideOf(p) == by &&
              (Piece.kindOf(p) == PieceKind.rook ||
                  Piece.kindOf(p) == PieceKind.queen)) {
            res.add(s);
            if (firstOnly) return res;
          }
          break;
        }
        ff += d[0];
        rr += d[1];
      }
    }
    return res;
  }

  bool get inCheck => isAttacked(kingSquare(turn), turn.opposite);

  bool get isCheckmate => inCheck && legalMoves.isEmpty;
  bool get isStalemate => !inCheck && legalMoves.isEmpty;

  bool get isInsufficientMaterial {
    final minors = <int>[];
    for (var s = 0; s < 64; s++) {
      final p = board[s];
      if (p == 0) continue;
      final k = Piece.kindOf(p);
      if (k == PieceKind.king) continue;
      if (k == PieceKind.pawn || k == PieceKind.rook || k == PieceKind.queen) {
        return false;
      }
      minors.add(s);
    }
    if (minors.length <= 1) return true;
    // Only bishops, all on the same colour.
    final allBishops =
        minors.every((s) => Piece.kindOf(board[s]) == PieceKind.bishop);
    if (allBishops) {
      final c = Sq.isLight(minors.first);
      return minors.every((s) => Sq.isLight(s) == c);
    }
    return false;
  }

  /// Material balance in pawns from White's point of view.
  int get materialBalance {
    var sum = 0;
    for (final p in board) {
      if (p == 0) continue;
      final v = PieceKind.value(Piece.kindOf(p));
      sum += Piece.isWhite(p) ? v : -v;
    }
    return sum;
  }

  // ───────────────────────── Move generation ─────────────────────────

  List<Move> get legalMoves => _legal ??= _generateLegal();

  List<Move> legalMovesFrom(int sq) =>
      legalMoves.where((m) => m.from == sq).toList();

  bool isLegal(Move m) => legalMoves.contains(m);

  /// Moves that follow piece movement rules but may leave the king in check.
  List<Move> get pseudoLegalMoves => _pseudoMoves();

  /// Squares of enemy pieces that would attack our king after [m]
  /// (non-empty means [m] is illegal because it exposes the king).
  List<int> kingAttackersAfter(Move m) {
    final next = _applyUnchecked(m);
    return next.attackersOf(next.kingSquare(turn), turn.opposite);
  }

  List<Move> _generateLegal() {
    final pseudo = _pseudoMoves();
    final res = <Move>[];
    for (final m in pseudo) {
      final next = _applyUnchecked(m);
      if (!next.isAttacked(next.kingSquare(turn), turn.opposite)) res.add(m);
    }
    return res;
  }

  List<Move> _pseudoMoves() {
    final moves = <Move>[];
    final us = turn;
    for (var s = 0; s < 64; s++) {
      final p = board[s];
      if (p == 0 || Piece.sideOf(p) != us) continue;
      final kind = Piece.kindOf(p);
      final f = Sq.file(s), r = Sq.rank(s);
      switch (kind) {
        case PieceKind.pawn:
          _pawnMoves(s, f, r, moves);
        case PieceKind.knight:
          _stepMoves(s, f, r, _knightD, moves);
        case PieceKind.bishop:
          _slideMoves(s, f, r, _diagD, moves);
        case PieceKind.rook:
          _slideMoves(s, f, r, _orthoD, moves);
        case PieceKind.queen:
          _slideMoves(s, f, r, _diagD, moves);
          _slideMoves(s, f, r, _orthoD, moves);
        case PieceKind.king:
          _stepMoves(s, f, r, _kingD, moves);
          _castleMoves(s, moves);
      }
    }
    return moves;
  }

  void _addPawn(int from, int to, List<Move> moves) {
    final r = Sq.rank(to);
    if (r == 7 || r == 0) {
      for (final k in const [
        PieceKind.queen,
        PieceKind.rook,
        PieceKind.bishop,
        PieceKind.knight
      ]) {
        moves.add(Move(from, to, k));
      }
    } else {
      moves.add(Move(from, to));
    }
  }

  void _pawnMoves(int s, int f, int r, List<Move> moves) {
    final dir = turn == Side.white ? 1 : -1;
    final startRank = turn == Side.white ? 1 : 6;
    final r1 = r + dir;
    if (Sq.valid(f, r1) && board[Sq.at(f, r1)] == 0) {
      _addPawn(s, Sq.at(f, r1), moves);
      final r2 = r + 2 * dir;
      if (r == startRank && board[Sq.at(f, r2)] == 0) {
        moves.add(Move(s, Sq.at(f, r2)));
      }
    }
    for (final df in const [-1, 1]) {
      final ff = f + df;
      if (!Sq.valid(ff, r1)) continue;
      final t = Sq.at(ff, r1);
      final target = board[t];
      if (target != 0 && Piece.sideOf(target) != turn) {
        _addPawn(s, t, moves);
      } else if (t == epSquare && target == 0) {
        moves.add(Move(s, t));
      }
    }
  }

  void _stepMoves(int s, int f, int r, List<List<int>> dirs, List<Move> moves) {
    for (final d in dirs) {
      final ff = f + d[0], rr = r + d[1];
      if (!Sq.valid(ff, rr)) continue;
      final t = Sq.at(ff, rr);
      final target = board[t];
      if (target == 0 || Piece.sideOf(target) != turn) moves.add(Move(s, t));
    }
  }

  void _slideMoves(int s, int f, int r, List<List<int>> dirs, List<Move> moves) {
    for (final d in dirs) {
      var ff = f + d[0], rr = r + d[1];
      while (Sq.valid(ff, rr)) {
        final t = Sq.at(ff, rr);
        final target = board[t];
        if (target == 0) {
          moves.add(Move(s, t));
        } else {
          if (Piece.sideOf(target) != turn) moves.add(Move(s, t));
          break;
        }
        ff += d[0];
        rr += d[1];
      }
    }
  }

  void _castleMoves(int s, List<Move> moves) {
    final them = turn.opposite;
    if (turn == Side.white && s == 4) {
      if (castling & 1 != 0 &&
          board[5] == 0 &&
          board[6] == 0 &&
          !isAttacked(4, them) &&
          !isAttacked(5, them) &&
          !isAttacked(6, them)) {
        moves.add(const Move(4, 6));
      }
      if (castling & 2 != 0 &&
          board[3] == 0 &&
          board[2] == 0 &&
          board[1] == 0 &&
          !isAttacked(4, them) &&
          !isAttacked(3, them) &&
          !isAttacked(2, them)) {
        moves.add(const Move(4, 2));
      }
    } else if (turn == Side.black && s == 60) {
      if (castling & 4 != 0 &&
          board[61] == 0 &&
          board[62] == 0 &&
          !isAttacked(60, them) &&
          !isAttacked(61, them) &&
          !isAttacked(62, them)) {
        moves.add(const Move(60, 62));
      }
      if (castling & 8 != 0 &&
          board[59] == 0 &&
          board[58] == 0 &&
          board[57] == 0 &&
          !isAttacked(60, them) &&
          !isAttacked(59, them) &&
          !isAttacked(58, them)) {
        moves.add(const Move(60, 58));
      }
    }
  }

  // ───────────────────────── Making moves ─────────────────────────

  bool isCapture(Move m) =>
      board[m.to] != 0 ||
      (Piece.kindOf(board[m.from]) == PieceKind.pawn &&
          Sq.file(m.from) != Sq.file(m.to));

  bool isCastle(Move m) =>
      Piece.kindOf(board[m.from]) == PieceKind.king &&
      (Sq.file(m.from) - Sq.file(m.to)).abs() == 2;

  /// The piece kind captured by [m] (handles en passant), or 0.
  int capturedKind(Move m) {
    if (board[m.to] != 0) return Piece.kindOf(board[m.to]);
    if (Piece.kindOf(board[m.from]) == PieceKind.pawn &&
        Sq.file(m.from) != Sq.file(m.to)) {
      return PieceKind.pawn;
    }
    return 0;
  }

  /// Plays a legal move. Throws [ArgumentError] when illegal.
  Position play(Move m) {
    if (!isLegal(m)) throw ArgumentError('Illegal move ${m.uci} in $fen');
    return _applyUnchecked(m);
  }

  Position _applyUnchecked(Move m) {
    final b = List<int>.of(board);
    final p = b[m.from];
    final kind = Piece.kindOf(p);
    var ep = -1;
    var half = halfmove + 1;
    var cast = castling;

    if (kind == PieceKind.pawn) {
      half = 0;
      if (m.to == epSquare && b[m.to] == 0 && Sq.file(m.from) != Sq.file(m.to)) {
        final capSq = Sq.at(Sq.file(m.to), Sq.rank(m.from));
        b[capSq] = 0;
      }
      if ((Sq.rank(m.to) - Sq.rank(m.from)).abs() == 2) {
        ep = (m.from + m.to) ~/ 2;
      }
    }
    if (b[m.to] != 0) half = 0;

    b[m.to] = m.promotion != 0 ? Piece.make(turn, m.promotion) : p;
    b[m.from] = 0;

    if (kind == PieceKind.king) {
      if (m.from == 4 && m.to == 6) {
        b[5] = b[7];
        b[7] = 0;
      } else if (m.from == 4 && m.to == 2) {
        b[3] = b[0];
        b[0] = 0;
      } else if (m.from == 60 && m.to == 62) {
        b[61] = b[63];
        b[63] = 0;
      } else if (m.from == 60 && m.to == 58) {
        b[59] = b[56];
        b[56] = 0;
      }
      cast &= turn == Side.white ? ~3 : ~12;
    }
    // Rook moves or captures update castling rights.
    for (final sq in [m.from, m.to]) {
      if (sq == 0) cast &= ~2;
      if (sq == 7) cast &= ~1;
      if (sq == 56) cast &= ~8;
      if (sq == 63) cast &= ~4;
    }

    return Position._(
      board: b,
      turn: turn.opposite,
      castling: cast,
      epSquare: ep,
      halfmove: half,
      fullmove: turn == Side.black ? fullmove + 1 : fullmove,
    );
  }

  /// Returns the same position with the other side to move (used for
  /// threat detection). Returns null if that would leave a king in check.
  Position? nullMove() {
    if (inCheck) return null;
    final p = Position._(
      board: board,
      turn: turn.opposite,
      castling: castling,
      epSquare: -1,
      halfmove: halfmove,
      fullmove: fullmove,
    );
    return p;
  }

  // ───────────────────────── Notation ─────────────────────────

  String san(Move m) {
    final p = board[m.from];
    final kind = Piece.kindOf(p);
    String s;
    if (isCastle(m)) {
      s = Sq.file(m.to) == 6 ? 'O-O' : 'O-O-O';
    } else if (kind == PieceKind.pawn) {
      final cap = isCapture(m);
      s = cap
          ? '${String.fromCharCode(97 + Sq.file(m.from))}x${Sq.name(m.to)}'
          : Sq.name(m.to);
      if (m.promotion != 0) {
        s += '=${PieceKind.letter(m.promotion).toUpperCase()}';
      }
    } else {
      final letter = PieceKind.letter(kind).toUpperCase();
      final others = legalMoves.where((o) =>
          o.to == m.to &&
          o.from != m.from &&
          board[o.from] == p);
      var dis = '';
      if (others.isNotEmpty) {
        final sameFile = others.any((o) => Sq.file(o.from) == Sq.file(m.from));
        final sameRank = others.any((o) => Sq.rank(o.from) == Sq.rank(m.from));
        if (!sameFile) {
          dis = String.fromCharCode(97 + Sq.file(m.from));
        } else if (!sameRank) {
          dis = '${Sq.rank(m.from) + 1}';
        } else {
          dis = Sq.name(m.from);
        }
      }
      s = '$letter$dis${board[m.to] != 0 ? 'x' : ''}${Sq.name(m.to)}';
    }
    final next = _applyUnchecked(m);
    if (next.inCheck) s += next.legalMoves.isEmpty ? '#' : '+';
    return s;
  }

  static String _cleanSan(String s) => s
      .replaceAll(RegExp(r'[+#!?]'), '')
      .replaceAll('0-0-0', 'O-O-O')
      .replaceAll('0-0', 'O-O')
      .replaceAll(RegExp(r'e\.?p\.?$'), '')
      .trim();

  Move? parseSan(String san) {
    final target = _cleanSan(san);
    if (target.isEmpty) return null;
    for (final m in legalMoves) {
      final s = _cleanSan(this.san(m));
      if (s == target) return m;
    }
    // Lenient: promotion without '=' (e.g. e8Q) or lowercase piece letters.
    final lenient = target.replaceAllMapped(
        RegExp(r'([a-h][18])([QRBNqrbn])$'), (mm) => '${mm[1]}=${mm[2]!.toUpperCase()}');
    if (lenient != target) return parseSan(lenient);
    return null;
  }

  Move? parseUci(String uci) {
    final m = Move.fromUci(uci);
    if (m == null) return null;
    if (isLegal(m)) return m;
    // Accept missing promotion piece (default queen).
    if (m.promotion == 0) {
      final q = Move(m.from, m.to, PieceKind.queen);
      if (isLegal(q)) return q;
    }
    return null;
  }

  /// Convenience: parse a move in SAN or UCI notation.
  Move? parseAny(String text) => parseUci(text) ?? parseSan(text);

  /// Number of leaf nodes at [depth] (used for testing move generation).
  int perft(int depth) {
    if (depth == 0) return 1;
    if (depth == 1) return legalMoves.length;
    var n = 0;
    for (final m in legalMoves) {
      n += _applyUnchecked(m).perft(depth - 1);
    }
    return n;
  }

  @override
  String toString() => fen;
}
