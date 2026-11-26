import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chess/chess_types.dart';
import '../../../core/chess/game.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/board/chess_board.dart';
import '../../../core/widgets/board/game_widgets.dart';
import '../../../core/widgets/glass.dart';
import '../../profile/application/profile_controller.dart';
import '../domain/content_models.dart';

/// Replays a game with commentary. In "guess the move" mode the learner
/// predicts the winner's moves.
class MasterGameScreen extends ConsumerStatefulWidget {
  const MasterGameScreen({super.key, required this.game, this.trackCompletion = true, this.onCompleted});

  final MasterGame game;
  final bool trackCompletion;
  final VoidCallback? onCompleted;

  @override
  ConsumerState<MasterGameScreen> createState() => _MasterGameScreenState();
}

class _MasterGameScreenState extends ConsumerState<MasterGameScreen> {
  late final ChessGame _g = ChessGame.fromMoves(widget.game.san);
  int _ply = 0;
  bool _guess = false;
  int _guessed = 0;
  int _tries = 0;
  String? _feedback;
  Timer? _auto;
  bool _completed = false;

  Side get _hero => widget.game.result == '0-1' ? Side.black : Side.white;

  void _go(int ply) {
    setState(() {
      _ply = ply.clamp(0, _g.ply);
      _feedback = null;
    });
    if (_ply == _g.ply && !_completed) {
      _completed = true;
      if (widget.trackCompletion) {
        ref.read(profileProvider.notifier).complete('master:${widget.game.id}', xp: 30);
      }
      widget.onCompleted?.call();
    }
    // In guess mode, auto-play the opponent's reply.
    if (_guess && _ply < _g.ply && _g.positions[_ply].turn != _hero) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted && _guess) _go(_ply + 1);
      });
    }
  }

  void _toggleAuto() {
    if (_auto != null) {
      _auto!.cancel();
      setState(() => _auto = null);
      return;
    }
    setState(() {
      _auto = Timer.periodic(const Duration(milliseconds: 1400), (_) {
        if (_ply >= _g.ply) {
          _auto?.cancel();
          setState(() => _auto = null);
        } else {
          _go(_ply + 1);
        }
      });
    });
  }

  void _onGuess(Move m) {
    final expected = _g.moves[_ply].move;
    _tries++;
    if (m == expected) {
      _guessed++;
      _feedback = 'Correct! ${_g.moves[_ply].san}';
      _go(_ply + 1);
      setState(() => _feedback = 'Correct! ${_g.moves[_ply - 1].san}');
    } else {
      setState(() => _feedback = 'Not the game move. Try again or tap Next to see it.');
    }
  }

  @override
  void dispose() {
    _auto?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final mg = widget.game;
    final pos = _g.positions[_ply];
    final last = _ply == 0 ? null : _g.moves[_ply - 1].move;
    final note = mg.notes[_ply];
    final canGuess = _guess && _ply < _g.ply && pos.turn == _hero;
    return AppScaffold(
      title: mg.title,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 32),
        children: [
          Text('${mg.white} vs ${mg.black}${mg.year > 0 ? ' · ${mg.event} ${mg.year}' : ''}',
              style: t.bodySmall, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          ChessBoardView(
            position: pos,
            orientation: _guess ? _hero : Side.white,
            interactive: canGuess,
            movableSide: _hero,
            lastMove: last,
            onMove: _onGuess,
          ),
          const SizedBox(height: 10),
          if (_feedback != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InfoBanner(
                icon: _feedback!.startsWith('Correct') ? Icons.check_circle_rounded : Icons.info_rounded,
                color: _feedback!.startsWith('Correct') ? AppColors.success : AppColors.amber,
                text: _feedback!,
              ),
            ),
          InfoBanner(
            icon: Icons.record_voice_over_rounded,
            color: AppColors.cyan,
            text: _ply == 0
                ? mg.summary
                : note ?? '${(_ply + 1) ~/ 2}${_ply.isOdd ? '.' : '...'} ${_g.moves[_ply - 1].san}',
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(onPressed: _ply == 0 ? null : () => _go(0), icon: const Icon(Icons.first_page_rounded)),
              const SizedBox(width: 6),
              IconButton.filledTonal(onPressed: _ply == 0 ? null : () => _go(_ply - 1), icon: const Icon(Icons.chevron_left_rounded)),
              const SizedBox(width: 6),
              IconButton.filled(
                onPressed: _guess ? null : _toggleAuto,
                icon: Icon(_auto != null ? Icons.pause_rounded : Icons.play_arrow_rounded),
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(onPressed: _ply >= _g.ply ? null : () => _go(_ply + 1), icon: const Icon(Icons.chevron_right_rounded)),
              const SizedBox(width: 6),
              IconButton.filledTonal(onPressed: _ply >= _g.ply ? null : () => _go(_g.ply), icon: const Icon(Icons.last_page_rounded)),
            ],
          ),
          const SizedBox(height: 8),
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: MoveStrip(sans: _g.sanMoves, selected: _ply == 0 ? null : _ply - 1, onTap: _guess ? null : (i) => _go(i + 1)),
          ),
          const SizedBox(height: 10),
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: SwitchListTile(
              value: _guess,
              onChanged: (v) {
                _auto?.cancel();
                setState(() {
                  _auto = null;
                  _guess = v;
                  _guessed = 0;
                  _tries = 0;
                });
                _go(0);
              },
              title: const Text('Guess the move'),
              subtitle: Text(_guess
                  ? 'Predict ${_hero.label}\'s moves · $_guessed correct / $_tries tries'
                  : 'Play as ${_hero.label} and predict the master\'s moves'),
              secondary: const Icon(Icons.psychology_rounded, color: AppColors.pink),
            ),
          ),
        ],
      ),
    );
  }
}
