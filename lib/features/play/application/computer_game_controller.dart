import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/chess/chess_types.dart';
import '../../../core/chess/game.dart';
import '../../../core/chess/position.dart';
import '../../../core/engine/engine.dart';
import '../../../core/engine/engine_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/board/chess_board.dart';
import '../domain/game_record.dart';

enum CoachMessageKind { hint, best, threat, info }

class CoachMessage {
  const CoachMessage(this.kind, this.text);
  final CoachMessageKind kind;
  final String text;
}

/// Game session against the engine. Owned by the game screen.
class ComputerGameController extends ChangeNotifier {
  ComputerGameController({
    required this.engine,
    required this.level,
    required this.playerSide,
    required this.playerName,
    this.assist = true,
    this.showEval = false,
    String? startFen,
    this.title,
  }) : game = ChessGame(start: startFen != null ? Position.fromFen(startFen) : null);

  final EngineService engine;
  final AiLevel level;
  final Side playerSide;
  final String playerName;
  final bool assist;
  final bool showEval;
  final String? title;
  final ChessGame game;

  bool thinking = false;
  bool busyCoach = false;
  List<BoardArrow> arrows = const [];
  CoachMessage? message;
  EngineScore? eval;
  int hintsUsed = 0;
  int undos = 0;
  bool _disposed = false;
  int _hintLevel = 0;
  final String id = DateTime.now().millisecondsSinceEpoch.toString();
  bool resultRecorded = false;

  Position get position => game.position;
  bool get isPlayerTurn => position.turn == playerSide && !game.isOver;
  bool get isOver => game.isOver;
  Move? get lastMove => game.lastMove?.move;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void start() {
    if (!isPlayerTurn && !isOver) unawaited(_botMove());
    if (showEval) unawaited(_refreshEval());
  }

  void userMove(Move m) {
    if (!isPlayerTurn || thinking) return;
    if (!game.play(m)) return;
    arrows = const [];
    message = null;
    _hintLevel = 0;
    _notify();
    if (!game.isOver) {
      unawaited(_botMove());
    } else if (showEval) {
      unawaited(_refreshEval());
    }
  }

  Future<void> _botMove() async {
    thinking = true;
    _notify();
    final started = DateTime.now();
    final snapshotPly = game.ply;
    final mv = await engine.pickMove(position, level);
    // Keep a natural rhythm: never reply instantly.
    final elapsed = DateTime.now().difference(started).inMilliseconds;
    if (elapsed < 450) await Future.delayed(Duration(milliseconds: 450 - elapsed));
    if (_disposed) return;
    thinking = false;
    if (mv != null && game.ply == snapshotPly && !game.isOver) {
      game.play(mv);
      if (showEval) unawaited(_refreshEval());
    }
    _notify();
  }

  Future<void> _refreshEval() async {
    final fen = position.fen;
    final r = await engine.analyse(fen, depth: 12, movetimeMs: 700);
    if (_disposed || position.fen != fen) return;
    eval = r.score;
    _notify();
  }

  bool get canUndo => !thinking && game.ply > 0 && assist;

  void undo() {
    if (!canUndo) return;
    // Undo the bot's reply and the player's move.
    game.undo();
    if (position.turn != playerSide && game.ply > 0) game.undo();
    if (position.turn != playerSide) {
      // Player is black and we undid the bot's first move: let it replay.
      unawaited(_botMove());
    }
    undos++;
    arrows = const [];
    message = null;
    _notify();
    if (showEval) unawaited(_refreshEval());
  }

  /// First press: highlights the piece to move. Second press: full arrow.
  Future<void> hint() async {
    if (!isPlayerTurn || busyCoach) return;
    busyCoach = true;
    _notify();
    final h = await engine.hint(position, depth: 14);
    busyCoach = false;
    if (h == null || _disposed) return _notify();
    hintsUsed++;
    if (_hintLevel == 0) {
      final piece = PieceKind.name(Piece.kindOf(position.board[h.move.from]));
      message = CoachMessage(CoachMessageKind.hint, 'Hint: look at your $piece on ${Sq.name(h.move.from)}.');
      arrows = [BoardArrow(h.move.from, h.move.from, color: AppColors.cyan)];
      _hintLevel = 1;
    } else {
      message = CoachMessage(CoachMessageKind.hint, 'Try ${h.san}.');
      arrows = [BoardArrow(h.move.from, h.move.to, color: AppColors.cyan)];
    }
    _notify();
  }

  Future<void> bestMove() async {
    if (!isPlayerTurn || busyCoach) return;
    busyCoach = true;
    _notify();
    final h = await engine.hint(position, depth: 18);
    busyCoach = false;
    if (h == null || _disposed) return _notify();
    hintsUsed++;
    message = CoachMessage(
      CoachMessageKind.best,
      'Best move: ${h.san} (${h.score.label}). Line: ${h.line.join(' ')}',
    );
    arrows = [BoardArrow(h.move.from, h.move.to, color: AppColors.success)];
    _notify();
  }

  Future<void> threat() async {
    if (!isPlayerTurn || busyCoach) return;
    if (position.inCheck) {
      message = const CoachMessage(CoachMessageKind.threat, 'You are in check! Deal with it first.');
      return _notify();
    }
    busyCoach = true;
    _notify();
    final t = await engine.threat(position);
    busyCoach = false;
    if (_disposed) return;
    if (t == null) {
      message = const CoachMessage(CoachMessageKind.threat, 'No threats detected.');
    } else {
      message = CoachMessage(CoachMessageKind.threat, t.description);
      arrows = [BoardArrow(t.move.from, t.move.to, color: AppColors.danger)];
    }
    _notify();
  }

  void clearCoach() {
    arrows = const [];
    message = null;
    _notify();
  }

  void resign() {
    if (game.isOver) return;
    game.resign(playerSide);
    _notify();
  }

  /// The bot accepts a draw when the position is roughly equal or worse for it.
  Future<bool> offerDraw() async {
    if (game.isOver || game.ply < 20) return false;
    final r = await engine.analyse(position.fen, depth: 12, movetimeMs: 600);
    final botWhite = playerSide == Side.black;
    final forBot = r.score.forWhite(botWhite);
    final accept = forBot <= 30;
    if (accept) {
      game.agreeDraw();
      _notify();
    }
    return accept;
  }

  /// Score from the player's perspective: 1, 0.5 or 0 (null if ongoing).
  double? get playerScore {
    if (!game.isOver) return null;
    final w = game.winner;
    if (w == null) return 0.5;
    return w == playerSide ? 1 : 0;
  }

  GameRecord toRecord({int? eloChange}) {
    final botName = 'Stockfish ${level.label}';
    return GameRecord(
      id: id,
      mode: GameMode.computer,
      white: playerSide == Side.white ? playerName : botName,
      black: playerSide == Side.black ? playerName : botName,
      result: game.resultString,
      status: game.status,
      date: DateTime.now(),
      moves: game.uciMoves,
      startFen: game.startPosition.fen,
      level: level.name,
      playerSide: playerSide,
      timeControl: 'Untimed',
      eloChange: eloChange,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
