import 'package:flutter/material.dart';

import '../../../core/analysis/move_classifier.dart';
import '../../../core/engine/engine.dart';
import '../../../core/theme/app_colors.dart';

Color classColor(MoveClass c) => switch (c) {
      MoveClass.brilliant => const Color(0xFF22D3EE),
      MoveClass.best => const Color(0xFF34D399),
      MoveClass.excellent => const Color(0xFF86EFAC),
      MoveClass.good => const Color(0xFFA3E635),
      MoveClass.book => const Color(0xFFD6A77A),
      MoveClass.inaccuracy => const Color(0xFFFACC15),
      MoveClass.mistake => const Color(0xFFFB923C),
      MoveClass.blunder => const Color(0xFFEF4444),
    };

IconData classIcon(MoveClass c) => switch (c) {
      MoveClass.brilliant => Icons.diamond_rounded,
      MoveClass.best => Icons.star_rounded,
      MoveClass.excellent => Icons.thumb_up_alt_rounded,
      MoveClass.good => Icons.check_rounded,
      MoveClass.book => Icons.menu_book_rounded,
      MoveClass.inaccuracy => Icons.help_outline_rounded,
      MoveClass.mistake => Icons.priority_high_rounded,
      MoveClass.blunder => Icons.close_rounded,
    };

/// Line chart of the evaluation over the game (White POV).
class EvalGraph extends StatelessWidget {
  const EvalGraph({super.key, required this.evals, this.selected, this.onSelect, this.markers = const {}});

  final List<EngineScore> evals;
  final int? selected;
  final ValueChanged<int>? onSelect;

  /// Position index → marker colour (e.g. blunders).
  final Map<int, Color> markers;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      void pick(Offset o) {
        if (onSelect == null || evals.length < 2) return;
        final i = (o.dx / c.maxWidth * (evals.length - 1)).round().clamp(0, evals.length - 1);
        onSelect!(i);
      }

      return GestureDetector(
        onTapDown: (d) => pick(d.localPosition),
        onHorizontalDragUpdate: (d) => pick(d.localPosition),
        child: SizedBox(
          height: 110,
          width: double.infinity,
          child: CustomPaint(painter: _EvalPainter(evals, selected, markers)),
        ),
      );
    });
  }
}

class _EvalPainter extends CustomPainter {
  _EvalPainter(this.evals, this.selected, this.markers);

  final List<EngineScore> evals;
  final int? selected;
  final Map<int, Color> markers;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14));
    canvas.save();
    canvas.clipRRect(r);
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF1B1F33));
    if (evals.length < 2) {
      canvas.restore();
      return;
    }
    double y(EngineScore s) {
      final w = winPercent(s) / 100; // 0..1 for white
      return size.height * (1 - w);
    }

    double x(int i) => i / (evals.length - 1) * size.width;
    final path = Path()..moveTo(0, size.height);
    for (var i = 0; i < evals.length; i++) {
      path.lineTo(x(i), y(evals[i]));
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFEDEDF4));
    canvas.drawLine(Offset(0, size.height / 2), Offset(size.width, size.height / 2),
        Paint()
          ..color = AppColors.primary.withValues(alpha: 0.6)
          ..strokeWidth = 1);
    markers.forEach((i, c) {
      if (i >= 0 && i < evals.length) {
        canvas.drawCircle(Offset(x(i), y(evals[i])), 4, Paint()..color = c);
      }
    });
    if (selected != null && selected! < evals.length) {
      final sx = x(selected!);
      canvas.drawLine(Offset(sx, 0), Offset(sx, size.height),
          Paint()
            ..color = AppColors.cyan
            ..strokeWidth = 2);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EvalPainter o) => o.selected != selected || o.evals != evals;
}
