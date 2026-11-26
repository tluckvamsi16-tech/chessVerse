import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Lightweight confetti celebration drawn with a CustomPainter.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key, this.count = 70});

  final int count;

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..forward();
  late final List<_Particle> _parts;

  @override
  void initState() {
    super.initState();
    final r = math.Random();
    const colors = [AppColors.primary, AppColors.cyan, AppColors.pink, AppColors.amber, AppColors.success];
    _parts = List.generate(widget.count, (_) {
      final angle = -math.pi / 2 + (r.nextDouble() - 0.5) * math.pi * 1.1;
      final speed = 0.55 + r.nextDouble() * 0.75;
      return _Particle(
        dx: math.cos(angle) * speed,
        dy: math.sin(angle) * speed,
        color: colors[r.nextInt(colors.length)],
        size: 5 + r.nextDouble() * 6,
        spin: (r.nextDouble() - 0.5) * 12,
      );
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(painter: _ConfettiPainter(_parts, _c.value)),
      );
}

class _Particle {
  _Particle({required this.dx, required this.dy, required this.color, required this.size, required this.spin});
  final double dx, dy, size, spin;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.parts, this.t);

  final List<_Particle> parts;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height * 0.32);
    final fade = (1 - t).clamp(0.0, 1.0);
    for (final p in parts) {
      final x = origin.dx + p.dx * size.width * 0.7 * t;
      final y = origin.dy + p.dy * size.height * 0.6 * t + 0.9 * size.height * t * t;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * t);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.55), const Radius.circular(2)),
        Paint()..color = p.color.withValues(alpha: fade),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
