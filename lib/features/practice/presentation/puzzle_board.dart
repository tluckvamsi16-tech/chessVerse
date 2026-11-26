import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/board/chess_board.dart';
import '../application/puzzle_solver.dart';

/// Board bound to a [PuzzleSolver] with hint and feedback highlights.
class PuzzleBoardView extends StatelessWidget {
  const PuzzleBoardView({super.key, required this.solver});

  final PuzzleSolver solver;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: solver,
      builder: (context, _) {
        final hl = <int, Color>{};
        final exp = solver.expected;
        if (solver.hintShown && exp != null && solver.canMove) {
          hl[exp.from] = AppColors.cyan.withValues(alpha: 0.55);
        }
        if (solver.status == SolveStatus.wrong && solver.lastMove != null) {
          hl[solver.lastMove!.to] = AppColors.danger.withValues(alpha: 0.55);
        }
        if (solver.status == SolveStatus.solved && solver.lastMove != null) {
          hl[solver.lastMove!.to] = AppColors.success.withValues(alpha: 0.55);
        }
        return ChessBoardView(
          position: solver.position,
          orientation: solver.solverSide,
          movableSide: solver.solverSide,
          interactive: solver.canMove,
          lastMove: solver.lastMove,
          highlights: hl,
          onMove: solver.userMove,
        );
      },
    );
  }
}
