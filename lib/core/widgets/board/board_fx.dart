import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../chess/chess_types.dart';

/// Visual effect types played on the board.
enum FxKind {
  pawnCrumble, // pawn captures: victim cracks and crumbles
  knightKnock, // knight captures: dust ring, victim knocked back spinning
  bishopSlice, // bishop captures: diagonal light slash cuts the victim in two
  rookShatter, // rook captures: shockwave, victim shatters into fragments
  queenBurst, // queen captures: gold spark burst, victim dissolves
  kingShield, // king captures: royal shield pulse, victim fades in a glow
  enPassantGhost, // en passant: the pawn fades away like a ghost
  promotionBeam, // promotion: a pillar of light
  castleTrail, // castling: gold trails behind king and rook
}

/// One effect instance.
class BoardFx {
  BoardFx({
    required this.kind,
    required this.square,
    this.victim = 0,
    this.direction = Offset.zero,
    this.intensity = 1,
    this.trails = const [],
    int? seed,
  }) : seed = seed ?? DateTime.now().microsecondsSinceEpoch;

  final FxKind kind;

  /// Square where the effect happens (victim square).
  final int square;

  /// Captured piece code (0 when there is none).
  final int victim;

  /// Unit direction of the attacking move in screen space.
  final Offset direction;

  /// 1 (pawn) … 3 (queen): scales particle counts and sizes.
  final double intensity;

  /// Castling trails as (from, to) squares.
  final List<(int, int)> trails;
  final int seed;

  static FxKind forAttacker(int kind) => switch (kind) {
        PieceKind.pawn => FxKind.pawnCrumble,
        PieceKind.knight => FxKind.knightKnock,
        PieceKind.bishop => FxKind.bishopSlice,
        PieceKind.rook => FxKind.rookShatter,
        PieceKind.queen => FxKind.queenBurst,
        _ => FxKind.kingShield,
      };

  static double intensityFor(int victimKind) => switch (victimKind) {
        PieceKind.queen => 3.0,
        PieceKind.rook => 2.2,
        PieceKind.bishop || PieceKind.knight => 1.6,
        _ => 1.0,
      };
}

Color _pieceColor(int piece) => Piece.isWhite(piece) ? const Color(0xFFF3EFE6) : const Color(0xFF2A2A30);
Color _pieceEdge(int piece) => Piece.isWhite(piece) ? const Color(0xFF8D877B) : const Color(0xFF0E0E10);
const _gold = Color(0xFFE8C98D);

/// Builds the widgets for [fx] at animation progress [t] (0..1).
List<Widget> buildFxLayer({
  required BoardFx fx,
  required double t,
  required double s,
  required Rect Function(int sq) rectOf,
  required String Function(int piece) assetOf,
  required double strength, // 1 = full, 0.6 = subtle
}) {
  final r = rectOf(fx.square);
  final widgets = <Widget>[];
  Widget victimImg() => Image.asset(assetOf(fx.victim), width: s, height: s, gaplessPlayback: true);

  // Particles / light first (under or over depending on effect).
  widgets.add(Positioned.fill(
    child: IgnorePointer(
      child: CustomPaint(painter: _FxPainter(fx: fx, t: t, s: s, rect: r, rectOf: rectOf, strength: strength)),
    ),
  ));

  if (fx.victim == 0) return widgets;

  switch (fx.kind) {
    case FxKind.pawnCrumble:
      // Jitter while cracking, then shrink and fade.
      final crack = (t / 0.3).clamp(0.0, 1.0);
      final fall = ((t - 0.25) / 0.35).clamp(0.0, 1.0);
      final jitter = crack < 1 ? math.sin(t * 120) * s * 0.025 : 0.0;
      widgets.insert(
        0,
        Positioned(
          left: r.left + jitter,
          top: r.top + fall * s * 0.15,
          width: s,
          height: s,
          child: Opacity(
            opacity: (1 - fall).clamp(0.0, 1.0),
            child: Transform.scale(scale: 1 - 0.4 * fall, child: victimImg()),
          ),
        ),
      );
    case FxKind.knightKnock:
      final k = Curves.easeOutCubic.transform(t);
      final d = fx.direction == Offset.zero ? const Offset(1, 0) : fx.direction;
      final off = d * s * 1.5 * k + Offset(0, -math.sin(math.pi * k) * s * 0.6);
      widgets.add(Positioned(
        left: r.left + off.dx,
        top: r.top + off.dy,
        width: s,
        height: s,
        child: Opacity(
          opacity: (1 - t * 1.1).clamp(0.0, 1.0),
          child: Transform.rotate(angle: (d.dx >= 0 ? 1 : -1) * 3.2 * k, child: victimImg()),
        ),
      ));
    case FxKind.bishopSlice:
      final cut = fx.direction == Offset.zero ? const Offset(0.7071, 0.7071) : fx.direction;
      final sep = Curves.easeOutCubic.transform(((t - 0.18) / 0.82).clamp(0.0, 1.0));
      final normal = Offset(-cut.dy, cut.dx);
      final fade = (1 - ((t - 0.45) / 0.55).clamp(0.0, 1.0));
      for (final side in const [1.0, -1.0]) {
        final o = normal * side * s * 0.45 * sep + Offset(0, s * 0.35 * sep * sep);
        widgets.add(Positioned(
          left: r.left + o.dx,
          top: r.top + o.dy,
          width: s,
          height: s,
          child: Opacity(
            opacity: fade,
            child: Transform.rotate(
              angle: side * 0.5 * sep,
              child: ClipPath(clipper: _HalfPlaneClipper(cut, side), child: victimImg()),
            ),
          ),
        ));
      }
    case FxKind.rookShatter:
      final rnd = math.Random(fx.seed);
      final k = Curves.easeOutQuad.transform(((t - 0.08) / 0.92).clamp(0.0, 1.0));
      for (var row = 0; row < 3; row++) {
        for (var col = 0; col < 3; col++) {
          final out = Offset(col - 1.0, row - 1.0) + Offset(rnd.nextDouble() - 0.5, rnd.nextDouble() - 0.5) * 0.8;
          final o = out * s * 0.9 * k * strength + Offset(0, s * 0.9 * k * k);
          widgets.add(Positioned(
            left: r.left + col * s / 3 + o.dx,
            top: r.top + row * s / 3 + o.dy,
            width: s / 3,
            height: s / 3,
            child: Opacity(
              opacity: (1 - k).clamp(0.0, 1.0),
              child: Transform.rotate(
                angle: (rnd.nextDouble() - 0.5) * 6 * k,
                child: ClipRect(
                  child: OverflowBox(
                    maxWidth: s,
                    maxHeight: s,
                    alignment: Alignment(col - 1.0, row - 1.0),
                    child: victimImg(),
                  ),
                ),
              ),
            ),
          ));
        }
      }
    case FxKind.queenBurst:
      final k = Curves.easeInCubic.transform(((t - 0.1) / 0.6).clamp(0.0, 1.0));
      widgets.insert(
        0,
        Positioned(
          left: r.left,
          top: r.top,
          width: s,
          height: s,
          child: Opacity(
            opacity: (1 - k).clamp(0.0, 1.0),
            child: Transform.rotate(
              angle: k * 4,
              child: Transform.scale(
                scale: 1 - k,
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(_gold.withValues(alpha: 0.6 * k), BlendMode.srcATop),
                  child: victimImg(),
                ),
              ),
            ),
          ),
        ),
      );
    case FxKind.kingShield:
    case FxKind.enPassantGhost:
      final k = Curves.easeOut.transform(t);
      widgets.insert(
        0,
        Positioned(
          left: r.left,
          top: r.top - k * s * 0.6,
          width: s,
          height: s,
          child: Opacity(
            opacity: (0.9 - k).clamp(0.0, 1.0),
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(
                (fx.kind == FxKind.kingShield ? _gold : const Color(0xFFB9D3F0)).withValues(alpha: 0.55),
                BlendMode.srcATop,
              ),
              child: victimImg(),
            ),
          ),
        ),
      );
    case FxKind.promotionBeam:
    case FxKind.castleTrail:
      break;
  }
  return widgets;
}

/// Clips to the half of a square on one [side] of a line through its centre.
class _HalfPlaneClipper extends CustomClipper<Path> {
  _HalfPlaneClipper(this.dir, this.side);
  final Offset dir;
  final double side;

  @override
  Path getClip(Size size) {
    final c = size.center(Offset.zero);
    final n = Offset(-dir.dy, dir.dx) * side;
    final corners = [Offset.zero, Offset(size.width, 0), Offset(size.width, size.height), Offset(0, size.height)];
    double f(Offset p) => (p - c).dx * n.dx + (p - c).dy * n.dy;
    final out = <Offset>[];
    for (var i = 0; i < 4; i++) {
      final a = corners[i], b = corners[(i + 1) % 4];
      final fa = f(a), fb = f(b);
      if (fa >= 0) out.add(a);
      if ((fa >= 0) != (fb >= 0)) {
        final u = fa / (fa - fb);
        out.add(Offset.lerp(a, b, u)!);
      }
    }
    final p = Path();
    if (out.isEmpty) return p;
    p.moveTo(out.first.dx, out.first.dy);
    for (final o in out.skip(1)) {
      p.lineTo(o.dx, o.dy);
    }
    return p..close();
  }

  @override
  bool shouldReclip(_HalfPlaneClipper o) => o.dir != dir || o.side != side;
}

class _FxPainter extends CustomPainter {
  _FxPainter({required this.fx, required this.t, required this.s, required this.rect, required this.rectOf, required this.strength});

  final BoardFx fx;
  final double t;
  final double s;
  final Rect rect;
  final Rect Function(int) rectOf;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final c = rect.center;
    final rnd = math.Random(fx.seed);
    final inten = fx.intensity * strength;
    switch (fx.kind) {
      case FxKind.pawnCrumble:
        // Crack lines.
        if (t < 0.32 && fx.victim != 0) {
          final crackP = Paint()
            ..color = Colors.black.withValues(alpha: 0.7)
            ..strokeWidth = s * 0.025
            ..style = PaintingStyle.stroke;
          for (var i = 0; i < 3; i++) {
            final a = rnd.nextDouble() * math.pi * 2;
            final path = Path()..moveTo(c.dx, c.dy);
            var p = c;
            for (var j = 0; j < 3; j++) {
              p += Offset(math.cos(a + (rnd.nextDouble() - 0.5)), math.sin(a + (rnd.nextDouble() - 0.5))) * s * 0.12 * (t / 0.32);
              path.lineTo(p.dx, p.dy);
            }
            canvas.drawPath(path, crackP);
          }
        }
        _shards(canvas, rnd, c, (t - 0.25) / 0.75, (8 + 6 * inten).round(), s * 0.07, upward: 0.6);
      case FxKind.knightKnock:
        final k = Curves.easeOut.transform(t);
        canvas.drawOval(
          Rect.fromCenter(center: c + Offset(0, s * 0.32), width: s * (0.6 + 1.4 * k), height: s * (0.18 + 0.4 * k)),
          Paint()
            ..color = const Color(0xFFBFB4A0).withValues(alpha: 0.55 * (1 - k))
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.06,
        );
        for (var i = 0; i < (6 * inten).round(); i++) {
          final dir = (i.isEven ? 1 : -1) * (0.4 + rnd.nextDouble());
          final pos = c + Offset(dir * s * 0.7 * k, s * 0.33 - rnd.nextDouble() * s * 0.25 * k);
          canvas.drawCircle(pos, s * (0.05 + 0.06 * k),
              Paint()..color = const Color(0xFFD8CEBC).withValues(alpha: 0.5 * (1 - k)));
        }
      case FxKind.bishopSlice:
        if (t < 0.38) {
          final k = (t / 0.38);
          final d = fx.direction == Offset.zero ? const Offset(0.7071, 0.7071) : fx.direction;
          final half = s * 0.9;
          final a = c - d * half, b = c + d * half;
          final head = Offset.lerp(a, b, Curves.easeOut.transform(math.min(1, k * 1.6)))!;
          final alpha = (1 - k).clamp(0.0, 1.0);
          canvas.drawLine(a, head,
              Paint()
                ..color = _gold.withValues(alpha: 0.35 * alpha)
                ..strokeWidth = s * 0.22
                ..strokeCap = StrokeCap.round
                ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
          canvas.drawLine(a, head,
              Paint()
                ..color = Colors.white.withValues(alpha: 0.95 * alpha)
                ..strokeWidth = s * 0.045
                ..strokeCap = StrokeCap.round);
        }
        _sparks(canvas, rnd, c, t, (6 * inten).round(), s * 0.5, Colors.white);
      case FxKind.rookShatter:
        final k = Curves.easeOut.transform(t);
        for (final lag in const [0.0, 0.18]) {
          final kk = ((k - lag) / (1 - lag)).clamp(0.0, 1.0);
          if (kk <= 0) continue;
          canvas.drawCircle(
            c,
            s * (0.35 + 1.5 * kk * (0.7 + 0.3 * strength)),
            Paint()
              ..color = Colors.white.withValues(alpha: 0.55 * (1 - kk))
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * 0.09 * (1 - kk),
          );
        }
        _shards(canvas, rnd, c, t, (6 * inten).round(), s * 0.05, upward: 0.9);
      case FxKind.queenBurst:
        final k = Curves.easeOutCubic.transform(t);
        canvas.drawCircle(
          c,
          s * (0.3 + 0.6 * k),
          Paint()
            ..shader = RadialGradient(colors: [
              _gold.withValues(alpha: 0.7 * (1 - k)),
              _gold.withValues(alpha: 0),
            ]).createShader(Rect.fromCircle(center: c, radius: s * (0.3 + 0.6 * k))),
        );
        final n = (14 + 6 * inten).round();
        for (var i = 0; i < n; i++) {
          final a = i / n * math.pi * 2 + rnd.nextDouble() * 0.3;
          final len = s * (0.6 + rnd.nextDouble() * 0.7) * strength;
          final p1 = c + Offset(math.cos(a), math.sin(a)) * len * k * 0.45;
          final p2 = c + Offset(math.cos(a), math.sin(a)) * len * k;
          canvas.drawLine(
              p1,
              p2,
              Paint()
                ..color = (i.isEven ? _gold : Colors.white).withValues(alpha: (1 - k).clamp(0.0, 1.0))
                ..strokeWidth = s * 0.035
                ..strokeCap = StrokeCap.round);
        }
      case FxKind.kingShield:
        for (final lag in const [0.0, 0.25]) {
          final kk = ((t - lag) / (1 - lag)).clamp(0.0, 1.0);
          if (kk <= 0) continue;
          final radius = s * (0.4 + 0.9 * kk);
          final path = Path();
          for (var i = 0; i < 6; i++) {
            final a = math.pi / 6 + i * math.pi / 3;
            final p = c + Offset(math.cos(a), math.sin(a)) * radius;
            i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
          }
          path.close();
          canvas.drawPath(
              path,
              Paint()
                ..color = _gold.withValues(alpha: 0.8 * (1 - kk))
                ..style = PaintingStyle.stroke
                ..strokeWidth = s * 0.06);
        }
      case FxKind.enPassantGhost:
        for (var i = 0; i < 6; i++) {
          final p = c + Offset((rnd.nextDouble() - 0.5) * s * 0.6, -t * s * (0.4 + rnd.nextDouble() * 0.6));
          canvas.drawCircle(p, s * 0.04, Paint()..color = const Color(0xFFB9D3F0).withValues(alpha: 0.6 * (1 - t)));
        }
      case FxKind.promotionBeam:
        final rise = Curves.easeOut.transform((t / 0.4).clamp(0.0, 1.0));
        final fade = 1 - ((t - 0.55) / 0.45).clamp(0.0, 1.0);
        final beam = Rect.fromLTRB(rect.left + s * 0.12, rect.bottom - s * 3.2 * rise, rect.right - s * 0.12, rect.bottom);
        canvas.drawRect(
          beam,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [_gold.withValues(alpha: 0.75 * fade), Colors.white.withValues(alpha: 0.0)],
            ).createShader(beam)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
        canvas.drawCircle(c, s * (0.45 + 0.2 * rise), Paint()..color = _gold.withValues(alpha: 0.35 * fade));
        for (var i = 0; i < 10; i++) {
          final p = Offset(rect.left + s * (0.15 + 0.7 * rnd.nextDouble()), rect.bottom - s * 2.6 * ((t + rnd.nextDouble()) % 1));
          canvas.drawCircle(p, s * 0.03, Paint()..color = Colors.white.withValues(alpha: 0.8 * fade));
        }
      case FxKind.castleTrail:
        final fade = (1 - t).clamp(0.0, 1.0);
        for (final tr in fx.trails) {
          final a = rectOf(tr.$1).center, b = rectOf(tr.$2).center;
          final head = Offset.lerp(a, b, Curves.easeOutCubic.transform((t * 2).clamp(0.0, 1.0)))!;
          canvas.drawLine(
              a,
              head,
              Paint()
                ..shader = LinearGradient(colors: [_gold.withValues(alpha: 0), _gold.withValues(alpha: 0.85 * fade)])
                    .createShader(Rect.fromPoints(a, head == a ? a + const Offset(1, 1) : head))
                ..strokeWidth = s * 0.16
                ..strokeCap = StrokeCap.round
                ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
        }
    }
  }

  /// Small triangular shards in the victim's colour, thrown out with gravity.
  void _shards(Canvas canvas, math.Random rnd, Offset c, double tt, int n, double size, {double upward = 0.6}) {
    if (fx.victim == 0) return;
    final k = tt.clamp(0.0, 1.0);
    if (k <= 0) return;
    final fill = Paint()..color = _pieceColor(fx.victim).withValues(alpha: (1 - k).clamp(0.0, 1.0));
    final edge = Paint()
      ..color = _pieceEdge(fx.victim).withValues(alpha: (1 - k).clamp(0.0, 1.0))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + (rnd.nextDouble() - 0.5) * math.pi * 1.6;
      final v = s * (0.6 + rnd.nextDouble() * 0.9) * strength;
      final pos = c +
          Offset((rnd.nextDouble() - 0.5) * s * 0.4, (rnd.nextDouble() - 0.3) * s * 0.4) +
          Offset(math.cos(a), math.sin(a) * upward) * v * k +
          Offset(0, s * 1.6 * k * k);
      final rot = rnd.nextDouble() * 6 + k * 8;
      final sz = size * (0.6 + rnd.nextDouble());
      final path = Path()
        ..moveTo(pos.dx + math.cos(rot) * sz, pos.dy + math.sin(rot) * sz)
        ..lineTo(pos.dx + math.cos(rot + 2.2) * sz, pos.dy + math.sin(rot + 2.2) * sz)
        ..lineTo(pos.dx + math.cos(rot + 4.1) * sz * 0.8, pos.dy + math.sin(rot + 4.1) * sz * 0.8)
        ..close();
      canvas.drawPath(path, fill);
      canvas.drawPath(path, edge);
    }
  }

  void _sparks(Canvas canvas, math.Random rnd, Offset c, double t, int n, double reach, Color color) {
    final k = Curves.easeOut.transform(((t - 0.15) / 0.85).clamp(0.0, 1.0));
    if (k <= 0) return;
    for (var i = 0; i < n; i++) {
      final a = rnd.nextDouble() * math.pi * 2;
      final p = c + Offset(math.cos(a), math.sin(a)) * reach * k * (0.5 + rnd.nextDouble());
      canvas.drawCircle(p, s * 0.025, Paint()..color = color.withValues(alpha: (1 - k).clamp(0.0, 1.0)));
    }
  }

  @override
  bool shouldRepaint(_FxPainter o) => o.t != t || o.fx != fx;
}
