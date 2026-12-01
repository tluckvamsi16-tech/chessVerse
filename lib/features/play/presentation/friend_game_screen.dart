import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chess/chess_types.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/nav.dart';
import '../../../core/widgets/board/chess_board.dart';
import '../../../core/widgets/board/game_widgets.dart';
import '../../../core/widgets/glass.dart';
import '../../analyze/presentation/game_analysis_screen.dart';
import '../../profile/application/profile_controller.dart';
import '../application/friend_game_controller.dart';
import '../data/game_repository.dart';
import '../domain/time_control.dart';
import 'game_over_sheet.dart';

class FriendGameScreen extends ConsumerStatefulWidget {
  const FriendGameScreen({
    super.key,
    required this.whiteName,
    required this.blackName,
    required this.timeControl,
    required this.layout,
    required this.handoff,
  });

  final String whiteName;
  final String blackName;
  final TimeControl timeControl;
  final PnpLayout layout;
  final bool handoff;

  @override
  ConsumerState<FriendGameScreen> createState() => _FriendGameScreenState();
}

class _FriendGameScreenState extends ConsumerState<FriendGameScreen> {
  late final FriendGameController c = FriendGameController(
    whiteName: widget.whiteName,
    blackName: widget.blackName,
    timeControl: widget.timeControl,
    layout: widget.layout,
    handoff: widget.handoff,
  )..addListener(_onChange);

  bool _endHandled = false;

  void _onChange() {
    if (!mounted) return;
    setState(() {});
    if (c.game.isOver && !_endHandled) {
      _endHandled = true;
      _handleEnd();
    }
  }

  Future<void> _handleEnd() async {
    await ref.read(gameRepositoryProvider).save(c.toRecord());
    ref.invalidate(gamesProvider);
    ref.read(profileProvider.notifier).recordFriendGame();
    HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 1700));
    if (!mounted) return;
    final w = c.game.winner;
    final action = await showGameOverDialog(
      context,
      winner: w,
      title: w == null ? 'Draw' : '${c.nameOf(w)} wins!',
      reason: '${w == null ? 'Draw' : '${w.label} won'} · ${c.game.status.label}',
    );
    if (!mounted) return;
    if (action == 'home') {
      goHome(context);
    } else if (action == 'analyze') {
      pushPage(context, GameAnalysisScreen(recordId: c.id));
    } else if (action == 'rematch') {
      replacePage(
        context,
        FriendGameScreen(
          whiteName: widget.blackName,
          blackName: widget.whiteName,
          timeControl: widget.timeControl,
          layout: widget.layout,
          handoff: widget.handoff,
        ),
      );
    }
  }

  @override
  void dispose() {
    c.removeListener(_onChange);
    c.dispose();
    super.dispose();
  }

  Future<bool> _ask(String title, String body, String confirm) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(confirm)),
        ],
      ),
    );
    return ok == true;
  }

  Widget _bar(Side s, {bool rotated = false}) {
    final pos = c.position;
    final w = PlayerBar(
      name: c.nameOf(s),
      subtitle: s == Side.white ? 'White' : 'Black',
      side: s,
      position: pos,
      isTurn: pos.turn == s && !c.game.isOver,
      clock: c.timed ? (s == Side.white ? c.whiteTime : c.blackTime) : null,
      clockActive: c.clockRunning && pos.turn == s && !c.paused,
      avatarIcon: s == Side.white ? Icons.circle_outlined : Icons.circle,
      gradient: s == Side.white ? AppColors.brandGradient : AppColors.warmGradient,
    );
    return rotated ? RotatedBox(quarterTurns: 2, child: w) : w;
  }

  @override
  Widget build(BuildContext context) {
    final pos = c.position;
    final orientation = c.orientation;
    final faceToFace = widget.layout == PnpLayout.faceToFace;
    final top = orientation.opposite;
    final bottom = orientation;

    return PopScope(
      canPop: c.game.isOver || c.game.ply == 0,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _ask('Leave the game?', 'The game is not finished and will not be saved.', 'Leave')) nav.pop();
      },
      child: AppScaffold(
        showHome: c.game.isOver || c.game.ply == 0,
        title: widget.timeControl.unlimited ? 'Pass & Play' : 'Pass & Play · ${widget.timeControl.label}',
        actions: [
          if (c.timed && !c.game.isOver)
            IconButton(
              tooltip: c.paused ? 'Resume' : 'Pause',
              onPressed: c.togglePause,
              icon: Icon(c.paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
            ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              switch (v) {
                case 'pgn':
                  Clipboard.setData(ClipboardData(text: c.game.toPgn(headers: {'White': widget.whiteName, 'Black': widget.blackName})));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PGN copied to clipboard')));
                case 'analyze':
                  pushPage(context, GameAnalysisScreen(recordId: c.id));
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'pgn', child: Text('Copy PGN')),
              if (c.game.isOver) const PopupMenuItem(value: 'analyze', child: Text('Analyze game')),
            ],
          ),
        ],
        body: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
              child: Column(
                children: [
                  _bar(top, rotated: faceToFace && top == Side.black),
                  const SizedBox(height: 8),
                  ChessBoardView(
                    position: pos,
                    orientation: orientation,
                    interactive: !c.game.isOver && !c.awaitingHandoff && !c.paused,
                    lastMove: c.lastMove,
                    onMove: c.move,
                    rotateBlackPieces: faceToFace,
                  ),
                  const SizedBox(height: 8),
                  _bar(bottom, rotated: faceToFace && bottom == Side.black),
                  const SizedBox(height: 10),
                  GlassCard(padding: const EdgeInsets.symmetric(vertical: 6), child: MoveStrip(sans: c.game.sanMoves)),
                  const SizedBox(height: 10),
                  if (c.game.isOver)
                    GradientButton(
                      label: 'Analyze this game',
                      icon: Icons.insights_rounded,
                      onPressed: () => pushPage(context, GameAnalysisScreen(recordId: c.id)),
                    )
                  else
                    BoardActionBar(actions: [
                      BoardAction(Icons.undo_rounded, 'Take back', c.game.ply == 0
                          ? null
                          : () async {
                              if (await _ask('Take back?', 'Both players agree to undo the last move.', 'Take back')) c.takeBack();
                            }),
                      BoardAction(Icons.handshake_outlined, 'Draw', () async {
                        if (await _ask('Agree to a draw?', 'Both players accept a draw.', 'Draw')) c.agreeDraw();
                      }),
                      BoardAction(Icons.flag_outlined, '${pos.turn.label} resigns', () async {
                        if (await _ask('${c.nameOf(pos.turn)} resigns?', 'The game will end immediately.', 'Resign')) {
                          c.resign(pos.turn);
                        }
                      }),
                    ]),
                ],
              ),
            ),
            if (c.awaitingHandoff) _HandoffOverlay(name: c.nameOf(pos.turn), side: pos.turn, onContinue: c.continueAfterHandoff),
            if (c.paused) _PausedOverlay(onResume: c.togglePause),
          ],
        ),
      ),
    );
  }
}

class _HandoffOverlay extends StatelessWidget {
  const _HandoffOverlay({required this.name, required this.side, required this.onContinue});

  final String name;
  final Side side;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Positioned.fill(
      child: GestureDetector(
        onTap: onContinue,
        child: Container(
          color: Colors.black.withValues(alpha: 0.72),
          alignment: Alignment.center,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.85, end: 1),
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutBack,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: GlassCard(
              margin: const EdgeInsets.all(32),
              padding: const EdgeInsets.all(26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const IconBadge(icon: Icons.swap_horiz_rounded, size: 64),
                  const SizedBox(height: 16),
                  Text('Pass the phone', style: t.headlineSmall?.copyWith(color: Colors.white)),
                  const SizedBox(height: 6),
                  Text("It's $name's turn (${side.label})", style: t.bodyLarge?.copyWith(color: Colors.white70)),
                  const SizedBox(height: 18),
                  const Pill(label: 'TAP ANYWHERE TO CONTINUE', color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PausedOverlay extends StatelessWidget {
  const _PausedOverlay({required this.onResume});
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.6),
        alignment: Alignment.center,
        child: GradientButton(label: 'Resume', icon: Icons.play_arrow_rounded, expand: false, onPressed: onResume),
      ),
    );
  }
}
