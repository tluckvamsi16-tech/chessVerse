import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chess/position.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/board/game_widgets.dart';
import '../../../core/widgets/glass.dart';
import '../../learn/data/content_repository.dart';
import '../../learn/domain/content_models.dart';
import '../../profile/application/profile_controller.dart';
import '../application/puzzle_solver.dart';
import 'puzzle_board.dart';

/// A training session over puzzles of one category (or mixed when null).
class PuzzleScreen extends ConsumerStatefulWidget {
  const PuzzleScreen({super.key, required this.category, this.limit, this.onSessionComplete});

  final String? category;

  /// When set, the session ends after this many puzzles (used by the Academy).
  final int? limit;
  final ValueChanged<int>? onSessionComplete;

  @override
  ConsumerState<PuzzleScreen> createState() => _PuzzleScreenState();
}

class _PuzzleScreenState extends ConsumerState<PuzzleScreen> {
  late final List<Puzzle> _queue;
  int _i = 0;
  late PuzzleSolver _solver;
  bool _recorded = false;
  int? _delta;
  int _solvedInSession = 0;

  @override
  void initState() {
    super.initState();
    final content = ref.read(contentProvider);
    final profile = ref.read(profileProvider);
    var list = widget.category == null ? List.of(content.puzzles) : content.puzzlesIn(widget.category!);
    if (widget.category == null) {
      list.shuffle(math.Random());
    } else {
      // Unsolved first, ordered by rating near the player's puzzle rating.
      final unsolved = list.where((p) => !profile.solvedPuzzles.contains(p.id)).toList();
      final solved = list.where((p) => profile.solvedPuzzles.contains(p.id)).toList();
      list = [...unsolved, ...solved];
    }
    if (widget.limit != null) list = list.take(widget.limit!).toList();
    _queue = list;
    _solver = _queue.isEmpty ? PuzzleSolver(fen: Position.startFen, solution: const []) : _make();
  }

  PuzzleSolver _make() {
    final s = PuzzleSolver(fen: _queue[_i].fen, solution: _queue[_i].solution)..addListener(_onSolver);
    return s;
  }

  void _onSolver() {
    if (!mounted) return;
    final s = _solver;
    if (!_recorded && (s.status == SolveStatus.solved || s.status == SolveStatus.revealed)) {
      _recorded = true;
      final clean = s.status == SolveStatus.solved && s.mistakes == 0 && !s.hintShown;
      if (clean) _solvedInSession++;
      _delta = ref.read(profileProvider.notifier).recordPuzzle(_queue[_i], solved: clean);
      HapticFeedback.mediumImpact();
    }
    setState(() {});
  }

  void _next() {
    if (_i + 1 >= _queue.length) {
      widget.onSessionComplete?.call(_solvedInSession);
      Navigator.pop(context);
      return;
    }
    _solver.removeListener(_onSolver);
    _solver.dispose();
    setState(() {
      _i++;
      _recorded = false;
      _delta = null;
      _solver = _make();
    });
  }

  @override
  void dispose() {
    _solver.removeListener(_onSolver);
    _solver.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (_queue.isEmpty) {
      return const AppScaffold(
        title: 'Puzzles',
        body: EmptyState(icon: Icons.extension_off_rounded, title: 'No puzzles here yet', message: 'Try another category.'),
      );
    }
    final p = _queue[_i];
    final cat = PuzzleCategory.byId(p.category);
    final s = _solver;
    final profile = ref.watch(profileProvider);
    final isMate = p.category == 'mate1' || p.category == 'backRank';
    final goal = isMate
        ? 'Checkmate in one'
        : p.category == 'mate2'
            ? 'Checkmate in two'
            : 'Find the best move';

    final (IconData icon, Color color, String text) = switch (s.status) {
      SolveStatus.playing => (Icons.touch_app_rounded, AppColors.primary, '${s.solverSide.label} to move. $goal.'),
      SolveStatus.wrong => (Icons.close_rounded, AppColors.danger, 'Not the best move — try again.'),
      SolveStatus.correctStep => (Icons.check_rounded, AppColors.success, 'Correct! Keep going…'),
      SolveStatus.solved => (Icons.celebration_rounded, AppColors.success,
          s.mistakes == 0 && !s.hintShown ? 'Solved! Excellent.' : 'Solved — try it cleanly next time.'),
      SolveStatus.revealed => (Icons.visibility_rounded, AppColors.amber, 'Here is the solution.'),
    };

    return AppScaffold(
      title: widget.category == null ? 'Mixed Puzzles' : cat.title,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Center(child: Pill(label: '${profile.puzzleRating}', icon: Icons.extension_rounded, color: AppColors.success)),
        ),
      ],
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
        child: Column(
          children: [
            Row(
              children: [
                Text('Puzzle ${_i + 1} of ${_queue.length}', style: t.labelLarge),
                const Spacer(),
                Pill(label: 'Rating ${p.rating}', color: AppColors.amber),
              ],
            ),
            const SizedBox(height: 10),
            PuzzleBoardView(solver: s),
            const SizedBox(height: 12),
            InfoBanner(icon: icon, color: color, text: text),
            if (_delta != null) ...[
              const SizedBox(height: 8),
              Text(
                'Puzzle rating ${_delta! >= 0 ? '+' : ''}$_delta',
                style: t.titleSmall?.copyWith(color: _delta! >= 0 ? AppColors.success : AppColors.danger),
              ),
            ],
            const SizedBox(height: 14),
            if (s.finished)
              GradientButton(
                label: _i + 1 >= _queue.length ? 'Finish session' : 'Next puzzle',
                icon: Icons.arrow_forward_rounded,
                onPressed: _next,
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: s.hintShown ? null : s.showHint,
                      icon: const Icon(Icons.lightbulb_outline_rounded),
                      label: const Text('Hint'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: s.reveal,
                      icon: const Icon(Icons.visibility_outlined),
                      label: const Text('Solution'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _next,
                      icon: const Icon(Icons.skip_next_rounded),
                      label: const Text('Skip'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
