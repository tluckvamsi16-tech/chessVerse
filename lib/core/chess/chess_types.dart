/// Core chess primitives used across ChessVerse.
///
/// Squares are integers 0..63 where a1 = 0, h1 = 7, a8 = 56, h8 = 63.
/// Pieces are encoded as integers: the low 3 bits hold the piece kind
/// (1 = pawn … 6 = king) and bit 3 marks a black piece.
library;

enum Side {
  white,
  black;

  Side get opposite => this == Side.white ? Side.black : Side.white;
  String get fenChar => this == Side.white ? 'w' : 'b';
  String get label => this == Side.white ? 'White' : 'Black';
}

abstract final class PieceKind {
  static const int none = 0;
  static const int pawn = 1;
  static const int knight = 2;
  static const int bishop = 3;
  static const int rook = 4;
  static const int queen = 5;
  static const int king = 6;

  static const List<String> _letters = ['', 'p', 'n', 'b', 'r', 'q', 'k'];

  static String letter(int kind) => _letters[kind];

  static int fromLetter(String c) {
    switch (c.toLowerCase()) {
      case 'p':
        return pawn;
      case 'n':
        return knight;
      case 'b':
        return bishop;
      case 'r':
        return rook;
      case 'q':
        return queen;
      case 'k':
        return king;
    }
    return none;
  }

  /// Conventional material values in pawns.
  static int value(int kind) => const [0, 1, 3, 3, 5, 9, 0][kind];

  static String name(int kind) =>
      const ['', 'pawn', 'knight', 'bishop', 'rook', 'queen', 'king'][kind];
}

abstract final class Piece {
  static const int blackFlag = 8;

  static int make(Side side, int kind) =>
      side == Side.white ? kind : (kind | blackFlag);
  static int kindOf(int piece) => piece & 7;
  static Side sideOf(int piece) =>
      (piece & blackFlag) != 0 ? Side.black : Side.white;
  static bool isWhite(int piece) => piece != 0 && (piece & blackFlag) == 0;
  static bool isBlack(int piece) => (piece & blackFlag) != 0;

  /// FEN character, e.g. 'P' or 'n'.
  static String fenChar(int piece) {
    final l = PieceKind.letter(kindOf(piece));
    return isWhite(piece) ? l.toUpperCase() : l;
  }

  static int fromFenChar(String c) {
    final kind = PieceKind.fromLetter(c);
    if (kind == PieceKind.none) return 0;
    final white = c.toUpperCase() == c;
    return make(white ? Side.white : Side.black, kind);
  }

  /// Asset code like 'wK' or 'bP' (matches the bundled piece images).
  static String assetCode(int piece) =>
      '${isWhite(piece) ? 'w' : 'b'}${PieceKind.letter(kindOf(piece)).toUpperCase()}';
}

abstract final class Sq {
  static int file(int sq) => sq & 7;
  static int rank(int sq) => sq >> 3;
  static int at(int file, int rank) => rank * 8 + file;
  static bool valid(int file, int rank) =>
      file >= 0 && file < 8 && rank >= 0 && rank < 8;

  static String name(int sq) =>
      '${String.fromCharCode(97 + file(sq))}${rank(sq) + 1}';

  static int parse(String s) {
    if (s.length != 2) return -1;
    final f = s.codeUnitAt(0) - 97;
    final r = s.codeUnitAt(1) - 49;
    if (!valid(f, r)) return -1;
    return at(f, r);
  }

  static bool isLight(int sq) => (file(sq) + rank(sq)) % 2 == 1;
}

/// A chess move. Promotion holds the [PieceKind] promoted to (or 0).
class Move {
  const Move(this.from, this.to, [this.promotion = 0]);

  final int from;
  final int to;
  final int promotion;

  String get uci =>
      '${Sq.name(from)}${Sq.name(to)}${promotion != 0 ? PieceKind.letter(promotion) : ''}';

  static Move? fromUci(String uci) {
    if (uci.length < 4 || uci.length > 5) return null;
    final f = Sq.parse(uci.substring(0, 2));
    final t = Sq.parse(uci.substring(2, 4));
    if (f < 0 || t < 0) return null;
    final p = uci.length == 5 ? PieceKind.fromLetter(uci[4]) : 0;
    return Move(f, t, p);
  }

  @override
  bool operator ==(Object other) =>
      other is Move &&
      other.from == from &&
      other.to == to &&
      other.promotion == promotion;

  @override
  int get hashCode => from | (to << 6) | (promotion << 12);

  @override
  String toString() => uci;
}

enum GameStatus {
  ongoing,
  checkmate,
  stalemate,
  insufficientMaterial,
  fiftyMoveRule,
  threefoldRepetition,
  resignation,
  timeout,
  drawAgreed,
}

extension GameStatusX on GameStatus {
  bool get isDraw =>
      this == GameStatus.stalemate ||
      this == GameStatus.insufficientMaterial ||
      this == GameStatus.fiftyMoveRule ||
      this == GameStatus.threefoldRepetition ||
      this == GameStatus.drawAgreed;

  String get label => switch (this) {
        GameStatus.ongoing => 'In progress',
        GameStatus.checkmate => 'Checkmate',
        GameStatus.stalemate => 'Stalemate',
        GameStatus.insufficientMaterial => 'Insufficient material',
        GameStatus.fiftyMoveRule => '50-move rule',
        GameStatus.threefoldRepetition => 'Threefold repetition',
        GameStatus.resignation => 'Resignation',
        GameStatus.timeout => 'Time out',
        GameStatus.drawAgreed => 'Draw agreed',
      };
}
