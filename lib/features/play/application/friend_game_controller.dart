import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/chess/chess_types.dart';
import '../../../core/chess/game.dart';
import '../../../core/chess/position.dart';
import '../domain/game_record.dart';
import '../domain/time_control.dart';

/// How the board is presented in pass-and-play mode.
enum PnpLayout {
  faceToFace('Face to face', 'Phone lies flat between you. Black\'s pieces and clock face the Black player.'),
  rotate('Rotate each turn', 'The board flips so the player to move is always at the bottom.'),
  fixed('Fixed', 'White always at the bottom.');

  const PnpLayout(this.label, this.description);
  final String label;
  final String description;
}

/// Local two-player game with chess clocks.
class FriendGameController extends ChangeNotifier {
  FriendGameController({
    required this.whiteName,
    required this.blackName,
    required this.timeControl,
    required this.layout,
    required this.handoff,
  })  : whiteTime = timeControl.initial,
        blackTime = timeControl.initial;

  final String whiteName;
  final String blackName;
  final TimeControl timeControl;
  final PnpLayout layout;
  final bool handoff;

  final ChessGame game = ChessGame();
  Duration whiteTime;
  Duration blackTime;
  Timer? _timer;
  DateTime? _lastTick;
  bool paused = false;

  /// True while the "pass the phone" screen is shown.
  bool awaitingHandoff = false;
  bool _disposed = false;
  final String id = DateTime.now().millisecondsSinceEpoch.toString();
  bool saved = false;

  Position get position => game.position;
  Move? get lastMove => game.lastMove?.move;
  bool get timed => !timeControl.unlimited;
  bool get clockRunning => _timer != null;

  Side get orientation => switch (layout) {
        PnpLayout.rotate => position.turn,
        _ => Side.white,
      };

  String nameOf(Side s) => s == Side.white ? whiteName : blackName;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void move(Move m) {
    if (game.isOver || awaitingHandoff || paused) return;
    final mover = position.turn;
    if (!game.play(m)) return;
    if (timed && game.ply > 1) {
      // Increment for the player who just moved (not on the very first move).
      if (mover == Side.white) {
        whiteTime += timeControl.increment;
      } else {
        blackTime += timeControl.increment;
      }
    }
    if (game.isOver) {
      _stopClock();
    } else {
      if (timed && game.ply >= 1) _startClock();
      if (handoff) {
        awaitingHandoff = true;
        _stopClock();
      }
    }
    _notify();
  }

  void continueAfterHandoff() {
    awaitingHandoff = false;
    if (timed && game.ply >= 1 && !game.isOver) _startClock();
    _notify();
  }

  void _startClock() {
    _timer?.cancel();
    _lastTick = DateTime.now();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());
  }

  void _stopClock() {
    _timer?.cancel();
    _timer = null;
  }

  void _tick() {
    if (paused || game.isOver) return;
    final now = DateTime.now();
    final dt = now.difference(_lastTick ?? now);
    _lastTick = now;
    if (position.turn == Side.white) {
      whiteTime -= dt;
      if (whiteTime <= Duration.zero) {
        whiteTime = Duration.zero;
        game.timeout(Side.white);
        _stopClock();
      }
    } else {
      blackTime -= dt;
      if (blackTime <= Duration.zero) {
        blackTime = Duration.zero;
        game.timeout(Side.black);
        _stopClock();
      }
    }
    _notify();
  }

  void togglePause() {
    if (!timed || game.isOver) return;
    paused = !paused;
    if (paused) {
      _stopClock();
    } else if (game.ply >= 1) {
      _startClock();
    }
    _notify();
  }

  /// Takes back the last move (both players must agree in the UI).
  void takeBack() {
    if (game.ply == 0) return;
    game.undo();
    awaitingHandoff = false;
    if (game.ply == 0) _stopClock();
    _notify();
  }

  void resign(Side side) {
    game.resign(side);
    _stopClock();
    _notify();
  }

  void agreeDraw() {
    game.agreeDraw();
    _stopClock();
    _notify();
  }

  GameRecord toRecord() => GameRecord(
        id: id,
        mode: GameMode.friend,
        white: whiteName,
        black: blackName,
        result: game.resultString,
        status: game.status,
        date: DateTime.now(),
        moves: game.uciMoves,
        timeControl: timeControl.unlimited ? 'No clock' : timeControl.label,
      );

  @override
  void dispose() {
    _disposed = true;
    _stopClock();
    super.dispose();
  }
}
