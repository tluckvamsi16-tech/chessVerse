import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chess/chess_types.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/confetti.dart';
import '../../../core/widgets/glass.dart';
import '../../settings/application/settings_controller.dart';

/// Result popup shown when a game ends. Returns 'analyze', 'rematch', 'home'
/// or null (dismissed — keep looking at the board).
Future<String?> showGameOverDialog(
  BuildContext context, {
  required Side? winner,
  required String title,
  required String reason,
  bool celebrate = true,
  int? eloDelta,
  int? elo,
}) {
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Game over',
    barrierColor: Colors.black.withValues(alpha: 0.65),
    transitionDuration: const Duration(milliseconds: 420),
    pageBuilder: (ctx, _, __) => _GameOverDialog(
      winner: winner,
      title: title,
      reason: reason,
      celebrate: celebrate,
      eloDelta: eloDelta,
      elo: elo,
    ),
    transitionBuilder: (ctx, a, _, child) {
      final curved = CurvedAnimation(parent: a, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn);
      return FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 0.85, end: 1.0).animate(curved), child: child),
      );
    },
  );
}

class _GameOverDialog extends ConsumerStatefulWidget {
  const _GameOverDialog({
    required this.winner,
    required this.title,
    required this.reason,
    required this.celebrate,
    this.eloDelta,
    this.elo,
  });

  final Side? winner;
  final String title;
  final String reason;
  final bool celebrate;
  final int? eloDelta;
  final int? elo;

  @override
  ConsumerState<_GameOverDialog> createState() => _GameOverDialogState();
}

class _GameOverDialogState extends ConsumerState<_GameOverDialog> with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(vsync: this, duration: const Duration(seconds: 14))
    ..repeat();

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pieces = ref.watch(pieceSetProvider);
    final w = widget.winner;
    final draw = w == null;
    final accent = draw ? AppColors.cyan : (widget.celebrate ? AppColors.primary : AppColors.danger);

    Widget king(Side s, double size) =>
        Image.asset(pieces.asset(Piece.assetCode(Piece.make(s, PieceKind.king))), width: size, height: size);

    final emblem = SizedBox(
      width: 150,
      height: 150,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _spin,
            builder: (_, __) => Transform.rotate(
              angle: _spin.value * 2 * math.pi,
              child: CustomPaint(size: const Size(150, 150), painter: _RaysPainter(accent)),
            ),
          ),
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surfaceDark2,
              border: Border.all(color: accent.withValues(alpha: 0.7), width: 2),
              boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.35), blurRadius: 30)],
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.elasticOut,
            builder: (_, v, child) => Transform.scale(scale: 0.4 + 0.6 * v, child: child),
            child: draw
                ? Row(mainAxisSize: MainAxisSize.min, children: [king(Side.white, 52), king(Side.black, 52)])
                : king(w, 76),
          ),
        ],
      ),
    );

    return Stack(
      children: [
        if (widget.celebrate && !draw) const Positioned.fill(child: IgnorePointer(child: ConfettiBurst(count: 120))),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26),
            child: Material(
              color: Colors.transparent,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 380),
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                decoration: BoxDecoration(
                  color: AppColors.surfaceDark,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 40, offset: const Offset(0, 16))],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    emblem,
                    const SizedBox(height: 14),
                    Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      style: t.headlineMedium?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(widget.reason, style: t.bodyMedium?.copyWith(color: AppColors.textMutedDark)),
                    if (widget.eloDelta != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Rating ${widget.elo ?? ''}', style: t.titleSmall?.copyWith(color: Colors.white)),
                            const SizedBox(width: 10),
                            Text(
                              widget.eloDelta! >= 0 ? '+${widget.eloDelta}' : '${widget.eloDelta}',
                              style: t.titleSmall?.copyWith(
                                color: widget.eloDelta! >= 0 ? AppColors.success : AppColors.danger,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    GradientButton(
                      label: 'Analyze game',
                      icon: Icons.insights_rounded,
                      onPressed: () => Navigator.pop(context, 'analyze'),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                        onPressed: () => Navigator.pop(context, 'rematch'),
                        icon: const Icon(Icons.replay_rounded, size: 19),
                        label: const Text('Rematch'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                        onPressed: () => Navigator.pop(context, 'home'),
                        icon: const Icon(Icons.home_rounded, size: 19),
                        label: const Text('Home'),
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('View board'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RaysPainter extends CustomPainter {
  _RaysPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final paint = Paint()..color = color.withValues(alpha: 0.18);
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx + r * math.cos(a - 0.09), c.dy + r * math.sin(a - 0.09))
        ..lineTo(c.dx + r * math.cos(a + 0.09), c.dy + r * math.sin(a + 0.09))
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_RaysPainter o) => o.color != color;
}

/// Short helper for screens.
void handleGameOverAction(BuildContext context, String? action, {required VoidCallback onAnalyze, required VoidCallback onRematch}) {
  switch (action) {
    case 'analyze':
      onAnalyze();
    case 'rematch':
      onRematch();
    case 'home':
      goHome(context);
  }
}
