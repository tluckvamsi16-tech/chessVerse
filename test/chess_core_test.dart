import 'package:chessverse/core/chess/chess_types.dart';
import 'package:chessverse/core/chess/game.dart';
import 'package:chessverse/core/chess/position.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Position', () {
    test('perft from the start position', () {
      final p = Position.initial;
      expect(p.perft(1), 20);
      expect(p.perft(2), 400);
      expect(p.perft(3), 8902);
    });

    test('perft kiwipete (castling, en passant, promotions)', () {
      final p = Position.fromFen('r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1');
      expect(p.perft(1), 48);
      expect(p.perft(2), 2039);
    });

    test('FEN round trip', () {
      const fen = 'r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3';
      expect(Position.fromFen(fen).fen, fen);
    });

    test('SAN generation and parsing with disambiguation', () {
      final p = Position.fromFen('7k/8/8/8/8/8/8/R3K2R w KQ - 0 1');
      final m = p.parseSan('Rad1')!;
      expect(p.san(m), 'Rad1');
      expect(p.parseSan('O-O'), isNotNull);
      expect(p.parseSan('Rxa8+'), isNull);
    });

    test('checkmate and stalemate detection', () {
      expect(Position.fromFen('6k1/5ppp/8/8/8/8/8/3R2K1 b - - 0 1').isCheckmate, isFalse);
      expect(Position.fromFen('3R2k1/5ppp/8/8/8/8/8/6K1 b - - 0 1').isCheckmate, isTrue);
      expect(Position.fromFen('7k/5Q2/6K1/8/8/8/8/8 b - - 0 1').isStalemate, isTrue);
    });
  });

  group('ChessGame', () {
    test("fool's mate", () {
      final g = ChessGame.fromMoves(['f3', 'e5', 'g4', 'Qh4#']);
      expect(g.status, GameStatus.checkmate);
      expect(g.winner, Side.black);
      expect(g.resultString, '0-1');
    });

    test('threefold repetition', () {
      final g = ChessGame.fromMoves(['Nf3', 'Nf6', 'Ng1', 'Ng8', 'Nf3', 'Nf6', 'Ng1', 'Ng8']);
      expect(g.status, GameStatus.threefoldRepetition);
    });

    test('undo restores the previous position', () {
      final g = ChessGame.fromMoves(['e4', 'e5']);
      g.undo();
      expect(g.ply, 1);
      expect(g.turn, Side.black);
    });

    test('PGN export and import', () {
      final g = ChessGame.fromMoves(['e4', 'e5', 'Nf3', 'Nc6', 'Bb5']);
      final parsed = PgnParser.parse(g.toPgn())!;
      expect(parsed.sanMoves, g.sanMoves);
    });
  });
}
