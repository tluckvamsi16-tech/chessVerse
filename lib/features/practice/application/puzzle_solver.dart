import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/chess/chess_types.dart';
import '../../../core/chess/position.dart';

enum SolveStatus { playing, wrong, correctStep, solved, revealed }

/// Drives a "find the best move" exercise (puzzles and lesson steps).
class PuzzleSolver extends ChangeNotifier {
  PuzzleSolver({
    required String fen,
    required this.solution,
    this.accept = const [],
    this.replyDelay = const Duration(milliseconds: 450),
  })  : start = Position.fromFen(fen),
        position = Position.fromFen(fen);

  final Position start;
  final List<String> solution;
  final List<String> accept;
  final Duration replyDelay;

  Position position;
  Move? lastMove;
  int index = 0;
  int mistakes = 0;
  SolveStatus status = SolveStatus.playing;
  bool hintShown = false;
  bool _disposed = false;
  int _token = 0;

  Side get solverSide => start.turn;
  bool get finished => status == SolveStatus.solved || status == SolveStatus.revealed;
  bool get canMove => !finished && status != SolveStatus.wrong && position.turn == solverSide;

  Move? get expected => index < solution.length ? position.parseUci(solution[index]) : null;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void userMove(Move m) {
    if (!canMove) return;
    final exp = expected;
    final after = position.play(m);
    final matches = exp != null && m == exp;
    final altAccepted = index == 0 && accept.contains(m.uci);
    final mates = after.isCheckmate;
    if (matches || altAccepted || mates) {
      position = after;
      lastMove = m;
      index++;
      if (mates || altAccepted || index >= solution.length) {
        status = SolveStatus.solved;
        _notify();
        return;
      }
      status = SolveStatus.correctStep;
      _notify();
      final token = ++_token;
      Future.delayed(replyDelay, () {
        if (_disposed || token != _token) return;
        _playReply();
      });
    } else {
      mistakes++;
      final before = position;
      position = after;
      lastMove = m;
      status = SolveStatus.wrong;
      _notify();
      final token = ++_token;
      Future.delayed(const Duration(milliseconds: 900), () {
        if (_disposed || token != _token) return;
        position = before;
        lastMove = null;
        status = SolveStatus.playing;
        _notify();
      });
    }
  }

  void _playReply() {
    if (index >= solution.length) {
      status = SolveStatus.solved;
      _notify();
      return;
    }
    final r = position.parseUci(solution[index]);
    if (r == null) {
      status = SolveStatus.solved;
      _notify();
      return;
    }
    position = position.play(r);
    lastMove = r;
    index++;
    status = index >= solution.length ? SolveStatus.solved : SolveStatus.playing;
    _notify();
  }

  void showHint() {
    hintShown = true;
    _notify();
  }

  /// Plays out the remaining solution with animation.
  Future<void> reveal() async {
    final token = ++_token;
    if (status == SolveStatus.wrong) {
      // Restore the correct position first.
      position = _replayTo(index);
      lastMove = null;
    }
    status = SolveStatus.revealed;
    _notify();
    while (index < solution.length) {
      await Future.delayed(const Duration(milliseconds: 650));
      if (_disposed || token != _token) return;
      final m = position.parseUci(solution[index]);
      if (m == null) break;
      position = position.play(m);
      lastMove = m;
      index++;
      _notify();
    }
  }

  Position _replayTo(int n) {
    var p = start;
    for (var i = 0; i < n && i < solution.length; i++) {
      final m = p.parseUci(solution[i]);
      if (m == null) break;
      p = p.play(m);
    }
    return p;
  }

  void reset() {
    _token++;
    position = start;
    lastMove = null;
    index = 0;
    status = SolveStatus.playing;
    hintShown = false;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
