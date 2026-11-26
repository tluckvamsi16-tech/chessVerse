import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chess/chess_types.dart';
import '../../../core/chess/position.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/board/chess_board.dart';
import '../../../core/widgets/glass.dart';
import '../../../core/widgets/board/game_widgets.dart';
import '../../profile/application/profile_controller.dart';
import '../domain/content_models.dart';

/// Practice board: play your side of the opening from memory. The app
/// answers with the book replies and explains every mistake.
class LineTrainerScreen extends ConsumerStatefulWidget {
  const LineTrainerScreen({super.key, required this.opening});

  final Opening opening;

  @override
  ConsumerState<LineTrainerScreen> createState() => _LineTrainerScreenState();
}

class _LineTrainerScreenState extends ConsumerState<LineTrainerScreen> {
  late Side _side = widget.opening.forWhite ? Side.white : Side.black;
  Position _pos = Position.initial;
  Move? _last;
  int _ply = 0;
  int _mistakes = 0;
  String? _msg;
  Color _msgColor = AppColors.primary;
  bool _hint = false;
  int _rounds = 0;

  Opening get o => widget.opening;
  bool get _done => _ply >= o.uci.length;

  @override
  void initState() {
    super.initState();
    _restart();
  }

  void _restart() {
    setState(() {
      _pos = Position.initial;
      _last = null;
      _ply = 0;
      _mistakes = 0;
      _hint = false;
      _msg = 'Play the ${o.name} as ${_side.label}. The trainer replies with the main line.';
      _msgColor = AppColors.primary;
    });
    _autoReply();
  }

  void _autoReply() {
    if (_done || _pos.turn == _side) return;
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted || _done || _pos.turn == _side) return;
      final m = _pos.parseUci(o.uci[_ply])!;
      setState(() {
        _msg = '${o.san[_ply]} — ${o.why[_ply]}';
        _msgColor = AppColors.cyan;
        _pos = _pos.play(m);
        _last = m;
        _ply++;
      });
      _checkDone();
    });
  }

  void _checkDone() {
    if (_done) {
      _rounds++;
      ref.read(profileProvider.notifier).addXp(_mistakes == 0 ? 15 : 5);
      setState(() {
        _msg = _mistakes == 0
            ? 'Perfect! You played the whole line without a mistake. (+15 XP)'
            : 'Line complete with $_mistakes mistake${_mistakes == 1 ? '' : 's'}. Try again for a perfect run!';
        _msgColor = AppColors.success;
      });
    }
  }

  void _onMove(Move m) {
    if (_done || _pos.turn != _side) return;
    final expected = _pos.parseUci(o.uci[_ply]);
    if (m == expected) {
      HapticFeedback.lightImpact();
      setState(() {
        _msg = 'Correct! ${o.san[_ply]} — ${o.why[_ply]}';
        _msgColor = AppColors.success;
        _pos = _pos.play(m);
        _last = m;
        _ply++;
        _hint = false;
      });
      _checkDone();
      _autoReply();
    } else {
      HapticFeedback.heavyImpact();
      final played = _pos.san(m);
      setState(() {
        _mistakes++;
        _msg = '$played is not the main line here. Think about the purpose: ${o.why[_ply]}';
        _msgColor = AppColors.danger;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final expected = !_done && _pos.turn == _side ? _pos.parseUci(o.uci[_ply]) : null;
    return AppScaffold(
      title: 'Practice · ${o.name}',
      actions: [
        IconButton(
          tooltip: 'Switch side',
          onPressed: () {
            _side = _side.opposite;
            _restart();
          },
          icon: const Icon(Icons.swap_vert_rounded),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 32),
        children: [
          Row(
            children: [
              Pill(label: 'You play ${_side.label}', color: AppColors.primary),
              const SizedBox(width: 8),
              Pill(label: 'Move ${(_ply ~/ 2) + 1}', color: AppColors.cyan),
              const Spacer(),
              Pill(label: '$_mistakes mistakes', color: _mistakes == 0 ? AppColors.success : AppColors.danger),
            ],
          ),
          const SizedBox(height: 10),
          ChessBoardView(
            position: _pos,
            orientation: _side,
            movableSide: _side,
            interactive: !_done && _pos.turn == _side,
            lastMove: _last,
            highlights: {if (_hint && expected != null) expected.from: AppColors.cyan.withValues(alpha: 0.55)},
            onMove: _onMove,
          ),
          const SizedBox(height: 10),
          if (_msg != null) InfoBanner(icon: Icons.school_rounded, color: _msgColor, text: _msg!),
          const SizedBox(height: 10),
          LinearProgressIndicator(value: _ply / o.uci.length, minHeight: 6, borderRadius: BorderRadius.circular(6)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: expected == null ? null : () => setState(() => _hint = true),
                  icon: const Icon(Icons.lightbulb_outline_rounded),
                  label: const Text('Hint'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _restart,
                  icon: const Icon(Icons.replay_rounded),
                  label: Text(_rounds > 0 ? 'Again' : 'Restart'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
