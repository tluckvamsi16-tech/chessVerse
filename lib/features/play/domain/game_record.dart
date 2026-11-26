import '../../../core/chess/chess_types.dart';
import '../../../core/chess/game.dart';
import '../../../core/chess/position.dart';

enum GameMode { computer, friend }

/// A finished (or saved) game stored locally.
class GameRecord {
  const GameRecord({
    required this.id,
    required this.mode,
    required this.white,
    required this.black,
    required this.result,
    required this.status,
    required this.date,
    required this.moves,
    this.startFen = Position.startFen,
    this.level,
    this.playerSide,
    this.timeControl,
    this.eloChange,
  });

  final String id;
  final GameMode mode;
  final String white;
  final String black;
  final String result; // 1-0, 0-1, 1/2-1/2, *
  final GameStatus status;
  final DateTime date;
  final List<String> moves; // UCI
  final String startFen;
  final String? level;
  final Side? playerSide;
  final String? timeControl;
  final int? eloChange;

  ChessGame toGame() => ChessGame.fromMoves(moves, startFen: startFen);

  /// Outcome from the user's point of view in computer games.
  String get outcomeLabel {
    if (result == '1/2-1/2') return 'Draw';
    if (result == '*') return 'Unfinished';
    if (mode == GameMode.friend || playerSide == null) {
      return result == '1-0' ? '$white won' : '$black won';
    }
    final userWon = (result == '1-0') == (playerSide == Side.white);
    return userWon ? 'Victory' : 'Defeat';
  }

  bool? get userWon {
    if (playerSide == null || result == '1/2-1/2' || result == '*') return null;
    return (result == '1-0') == (playerSide == Side.white);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'mode': mode.index,
        'white': white,
        'black': black,
        'result': result,
        'status': status.index,
        'date': date.millisecondsSinceEpoch,
        'moves': moves,
        'startFen': startFen,
        'level': level,
        'playerSide': playerSide?.index,
        'timeControl': timeControl,
        'eloChange': eloChange,
      };

  factory GameRecord.fromJson(Map<String, dynamic> j) => GameRecord(
        id: j['id'] as String,
        mode: GameMode.values[j['mode'] as int? ?? 0],
        white: j['white'] as String? ?? 'White',
        black: j['black'] as String? ?? 'Black',
        result: j['result'] as String? ?? '*',
        status: GameStatus.values[j['status'] as int? ?? 0],
        date: DateTime.fromMillisecondsSinceEpoch(j['date'] as int? ?? 0),
        moves: List<String>.from(j['moves'] as List? ?? const []),
        startFen: j['startFen'] as String? ?? Position.startFen,
        level: j['level'] as String?,
        playerSide: j['playerSide'] == null ? null : Side.values[j['playerSide'] as int],
        timeControl: j['timeControl'] as String?,
        eloChange: j['eloChange'] as int?,
      );
}
