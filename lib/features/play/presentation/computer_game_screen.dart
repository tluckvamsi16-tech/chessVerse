import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chess/chess_types.dart';
import '../../../core/engine/engine.dart';
import '../../../core/engine/engine_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/nav.dart';
import '../../../core/widgets/board/chess_board.dart';
import '../../../core/widgets/board/game_widgets.dart';
import '../../../core/widgets/glass.dart';
import '../../analyze/presentation/game_analysis_screen.dart';
import '../../profile/application/profile_controller.dart';
import '../application/computer_game_controller.dart';
import '../data/game_repository.dart';
import 'game_over_sheet.dart';

class ComputerGameScreen extends ConsumerStatefulWidget {
  const ComputerGameScreen({
    super.key,
    required this.level,
    required this.playerSide,
    this.assist = true,
    this.showEval = false,
    this.startFen,
    this.title,
    this.onFinished,
  });

  final AiLevel level;
  final Side playerSide;
  final bool assist;
  final bool showEval;
  final String? startFen;
  final String? title;

  /// Called once with the player's score (1, 0.5, 0) when the game ends.
  final ValueChanged<double>? onFinished;

  @override
  ConsumerState<ComputerGameScreen> createState() => _ComputerGameScreenState();
}

class _ComputerGameScreenState extends ConsumerState<ComputerGameScreen> {
  late final ComputerGameController c;
  late Side _orientation = widget.playerSide;
  bool _endHandled = false;

  @override
  void initState() {
    super.initState();
    c = ComputerGameController(
      engine: ref.read(engineServiceProvider),
      level: widget.level,
      playerSide: widget.playerSide,
      playerName: ref.read(profileProvider).name,
      assist: widget.assist,
      showEval: widget.showEval,
      startFen: widget.startFen,
      title: widget.title,
    )..addListener(_onChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => c.start());
  }

  void _onChange() {
    if (!mounted) return;
    setState(() {});
    if (c.isOver && !_endHandled) {
      _endHandled = true;
      _handleEnd();
    }
  }

  Future<void> _handleEnd() async {
    final score = c.playerScore ?? 0.5;
    final profile = ref.read(profileProvider.notifier);
    EloUpdate? elo;
    // Only full games from the initial position are rated.
    final rated = widget.startFen == null && c.game.ply >= 4;
    if (rated) elo = profile.recordBotGame(level: widget.level, score: score);
    final repo = ref.read(gameRepositoryProvider);
    await repo.save(c.toRecord(eloChange: elo?.delta));
    ref.invalidate(gamesProvider);
    widget.onFinished?.call(score);
    HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 1700));
    if (!mounted) return;
    final won = score == 1 ? true : (score == 0 ? false : null);
    final status = c.game.status;
    final title = won == null ? 'Draw' : (won ? 'Victory!' : '${c.game.winner!.label} wins');
    final action = await showGameOverDialog(
      context,
      winner: c.game.winner,
      title: title,
      reason: status.label,
      celebrate: won == true,
      eloDelta: elo?.delta,
      elo: elo?.after,
    );
    if (!mounted) return;
    if (action == 'home') {
      goHome(context);
    } else if (action == 'analyze') {
      pushPage(context, GameAnalysisScreen(recordId: c.id));
    } else if (action == 'rematch') {
      replacePage(
        context,
        ComputerGameScreen(
          level: widget.level,
          playerSide: widget.playerSide.opposite,
          assist: widget.assist,
          showEval: widget.showEval,
          startFen: widget.startFen,
          title: widget.title,
          onFinished: widget.onFinished,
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

  Future<void> _confirmResign() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Resign this game?'),
        content: const Text('The game will count as a loss.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Resign')),
        ],
      ),
    );
    if (ok == true) c.resign();
  }

  Future<void> _offerDraw() async {
    final accepted = await c.offerDraw();
    if (!mounted || accepted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('The computer declines the draw.')));
  }

  Future<bool> _confirmLeave() async {
    if (c.isOver || c.game.ply < 2) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave the game?'),
        content: const Text('Leaving an unfinished game counts as a resignation.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Stay')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Leave')),
        ],
      ),
    );
    if (ok == true) {
      c.resign();
      await Future.delayed(const Duration(milliseconds: 50));
    }
    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final pos = c.position;
    final botSide = widget.playerSide.opposite;
    final top = _orientation == widget.playerSide ? botSide : widget.playerSide;
    final bottom = top.opposite;

    Widget bar(Side s) => s == widget.playerSide
        ? PlayerBar(
            name: profile.name,
            subtitle: '${profile.elo}',
            side: s,
            position: pos,
            isTurn: pos.turn == s && !c.isOver,
            avatarIcon: Icons.person_rounded,
          )
        : PlayerBar(
            name: 'Stockfish · ${widget.level.label}',
            subtitle: '${widget.level.elo}',
            side: s,
            position: pos,
            isTurn: pos.turn == s && !c.isOver,
            thinking: c.thinking,
            avatarIcon: Icons.memory_rounded,
            gradient: AppColors.gradientFor(widget.level.index + 1),
          );

    final msg = c.message;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _confirmLeave()) nav.pop();
      },
      child: AppScaffold(
        showHome: c.isOver,
        title: widget.title ?? 'vs ${widget.level.label}',
        actions: [
          IconButton(
            tooltip: 'Flip board',
            onPressed: () => setState(() => _orientation = _orientation.opposite),
            icon: const Icon(Icons.swap_vert_rounded),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              switch (v) {
                case 'draw':
                  _offerDraw();
                case 'resign':
                  _confirmResign();
                case 'pgn':
                  Clipboard.setData(ClipboardData(text: c.game.toPgn()));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PGN copied to clipboard')));
                case 'analyze':
                  if (c.isOver) pushPage(context, GameAnalysisScreen(recordId: c.id));
              }
            },
            itemBuilder: (_) => [
              if (!c.isOver) const PopupMenuItem(value: 'draw', child: Text('Offer draw')),
              if (!c.isOver) const PopupMenuItem(value: 'resign', child: Text('Resign')),
              const PopupMenuItem(value: 'pgn', child: Text('Copy PGN')),
              if (c.isOver) const PopupMenuItem(value: 'analyze', child: Text('Analyze game')),
            ],
          ),
        ],
        body: LayoutBuilder(builder: (context, box) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
            child: Column(
              children: [
                bar(top),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.showEval) ...[
                      SizedBox(
                        height: box.maxWidth - 24 - 20,
                        child: EvalBar(score: c.eval, flipped: _orientation == Side.black),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: ChessBoardView(
                        position: pos,
                        orientation: _orientation,
                        movableSide: widget.playerSide,
                        interactive: c.isPlayerTurn && !c.thinking,
                        lastMove: c.lastMove,
                        arrows: c.arrows,
                        onMove: c.userMove,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                bar(bottom),
                const SizedBox(height: 8),
                if (msg != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InfoBanner(
                      icon: switch (msg.kind) {
                        CoachMessageKind.threat => Icons.warning_amber_rounded,
                        CoachMessageKind.best => Icons.star_rounded,
                        _ => Icons.lightbulb_rounded,
                      },
                      color: switch (msg.kind) {
                        CoachMessageKind.threat => AppColors.danger,
                        CoachMessageKind.best => AppColors.success,
                        _ => AppColors.cyan,
                      },
                      text: msg.text,
                      onClose: c.clearCoach,
                    ),
                  ),
                GlassCard(padding: const EdgeInsets.symmetric(vertical: 6), child: MoveStrip(sans: c.game.sanMoves)),
                const SizedBox(height: 10),
                if (c.isOver)
                  GradientButton(
                    label: 'Analyze this game',
                    icon: Icons.insights_rounded,
                    onPressed: () => pushPage(context, GameAnalysisScreen(recordId: c.id)),
                  )
                else
                  BoardActionBar(actions: [
                    BoardAction(Icons.lightbulb_outline_rounded, 'Hint',
                        widget.assist && c.isPlayerTurn && !c.busyCoach ? c.hint : null,
                        color: AppColors.amber),
                    BoardAction(Icons.star_outline_rounded, 'Best move',
                        widget.assist && c.isPlayerTurn && !c.busyCoach ? c.bestMove : null,
                        color: AppColors.success),
                    BoardAction(Icons.warning_amber_rounded, 'Threat',
                        widget.assist && c.isPlayerTurn && !c.busyCoach ? c.threat : null,
                        color: AppColors.danger),
                    BoardAction(Icons.undo_rounded, 'Undo', c.canUndo ? c.undo : null),
                    BoardAction(Icons.flag_outlined, 'Resign', _confirmResign),
                  ]),
                if (c.busyCoach)
                  const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator(minHeight: 3)),
              ],
            ),
          );
        }),
      ),
    );
  }
}
