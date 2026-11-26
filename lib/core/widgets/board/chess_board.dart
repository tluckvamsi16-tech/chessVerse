import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/settings/application/settings_controller.dart';
import '../../chess/chess_types.dart';
import '../../chess/position.dart';
import '../../theme/board_theme.dart';

class BoardArrow {
  const BoardArrow(this.from, this.to, {this.color});

  final int from;
  final int to;
  final Color? color;

  factory BoardArrow.uci(String uci, {Color? color}) {
    final m = Move.fromUci(uci)!;
    return BoardArrow(m.from, m.to, color: color);
  }
}

/// Interactive chessboard supporting tap-to-move, drag & drop, legal move
/// hints, arrows, highlights, move animation and promotion selection.
class ChessBoardView extends ConsumerStatefulWidget {
  const ChessBoardView({
    super.key,
    required this.position,
    this.orientation = Side.white,
    this.interactive = true,
    this.movableSide,
    this.lastMove,
    this.arrows = const [],
    this.highlights = const {},
    this.onMove,
    this.borderRadius = 16,
    this.showCoordinates,
    this.animate = true,
  });

  final Position position;
  final Side orientation;
  final bool interactive;

  /// Only pieces of this side can be moved (null = side to move).
  final Side? movableSide;
  final Move? lastMove;
  final List<BoardArrow> arrows;
  final Map<int, Color> highlights;
  final ValueChanged<Move>? onMove;
  final double borderRadius;
  final bool? showCoordinates;
  final bool animate;

  @override
  ConsumerState<ChessBoardView> createState() => _ChessBoardViewState();
}

class _ChessBoardViewState extends ConsumerState<ChessBoardView> with SingleTickerProviderStateMixin {
  int? _selected;
  int? _dragFrom;
  Offset? _dragPos;
  bool _skipNextAnimation = false;

  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));
  int? _animFrom;
  int? _animTo;

  @override
  void didUpdateWidget(covariant ChessBoardView old) {
    super.didUpdateWidget(old);
    if (old.position.fen != widget.position.fen) {
      _selected = null;
      final lm = widget.lastMove;
      final justPlayed = lm != null &&
          (old.position.board[lm.to] != widget.position.board[lm.to] ||
              old.position.board[lm.from] != widget.position.board[lm.from]);
      if (widget.animate && lm != null && lm != old.lastMove && justPlayed && !_skipNextAnimation) {
        final ms = ref.read(settingsProvider).animationMs;
        if (ms > 0) {
          _anim.duration = Duration(milliseconds: ms);
          _animFrom = lm.from;
          _animTo = lm.to;
          _anim.forward(from: 0).whenComplete(() {
            if (mounted) setState(() => _animFrom = _animTo = null);
          });
        }
      }
      _skipNextAnimation = false;
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Side get _movable => widget.movableSide ?? widget.position.turn;

  bool _canMovePiece(int sq) {
    if (!widget.interactive || widget.onMove == null) return false;
    final p = widget.position.board[sq];
    if (p == 0) return false;
    return Piece.sideOf(p) == _movable && widget.position.turn == _movable;
  }

  int _squareAt(Offset local, double size) {
    final s = size / 8;
    final col = (local.dx / s).floor().clamp(0, 7);
    final row = (local.dy / s).floor().clamp(0, 7);
    return widget.orientation == Side.white ? Sq.at(col, 7 - row) : Sq.at(7 - col, row);
  }

  Offset _squareOrigin(int sq, double size) {
    final s = size / 8;
    final f = Sq.file(sq), r = Sq.rank(sq);
    final col = widget.orientation == Side.white ? f : 7 - f;
    final row = widget.orientation == Side.white ? 7 - r : r;
    return Offset(col * s, row * s);
  }

  Future<void> _tryMove(int from, int to, {bool dragged = false}) async {
    final pos = widget.position;
    final candidates = pos.legalMoves.where((m) => m.from == from && m.to == to).toList();
    if (candidates.isEmpty) return;
    Move move = candidates.first;
    if (candidates.length > 1) {
      final auto = ref.read(settingsProvider).autoQueen;
      final kind = auto ? PieceKind.queen : await _askPromotion(pos.turn);
      if (kind == null) return;
      move = candidates.firstWhere((m) => m.promotion == kind, orElse: () => candidates.first);
    }
    if (ref.read(settingsProvider).haptics) {
      pos.isCapture(move) ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();
    }
    if (ref.read(settingsProvider).sounds) SystemSound.play(SystemSoundType.click);
    _skipNextAnimation = dragged;
    setState(() => _selected = null);
    widget.onMove?.call(move);
  }

  Future<int?> _askPromotion(Side side) {
    final set = ref.read(pieceSetProvider);
    return showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Promote to'),
        content: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final k in const [PieceKind.queen, PieceKind.rook, PieceKind.bishop, PieceKind.knight])
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => Navigator.pop(ctx, k),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Image.asset(set.asset(Piece.assetCode(Piece.make(side, k))), width: 52, height: 52),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _onTapUp(Offset local, double size) {
    if (!widget.interactive) return;
    final sq = _squareAt(local, size);
    final sel = _selected;
    if (sel != null) {
      if (sel == sq) {
        setState(() => _selected = null);
        return;
      }
      final legal = widget.position.legalMoves.any((m) => m.from == sel && m.to == sq);
      if (legal) {
        _tryMove(sel, sq);
        return;
      }
    }
    setState(() => _selected = _canMovePiece(sq) ? sq : null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(boardThemeProvider);
    final pieces = ref.watch(pieceSetProvider);
    final settings = ref.watch(settingsProvider);
    final coords = widget.showCoordinates ?? settings.showCoordinates;

    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(builder: (context, c) {
        final size = c.maxWidth;
        final s = size / 8;
        final pos = widget.position;
        final legalTargets = <int>{};
        final from = _dragFrom ?? _selected;
        if (from != null && settings.showLegalMoves) {
          for (final m in pos.legalMoves) {
            if (m.from == from) legalTargets.add(m.to);
          }
        }
        int? checkSq;
        if (pos.inCheck) checkSq = pos.kingSquare(pos.turn);

        final children = <Widget>[
          Positioned.fill(
            child: CustomPaint(
              painter: _BoardPainter(
                theme: theme,
                orientation: widget.orientation,
                lastMove: settings.highlightLastMove ? widget.lastMove : null,
                selected: from,
                checkSquare: checkSq,
                highlights: widget.highlights,
                coordinates: coords,
              ),
            ),
          ),
        ];

        for (var sq = 0; sq < 64; sq++) {
          final p = pos.board[sq];
          if (p == 0) continue;
          if (sq == _dragFrom && _dragPos != null) continue;
          if (sq == _animTo && _animFrom != null) continue;
          final o = _squareOrigin(sq, size);
          children.add(Positioned(
            left: o.dx,
            top: o.dy,
            width: s,
            height: s,
            child: _PieceImage(asset: pieces.asset(Piece.assetCode(p))),
          ));
        }

        if (_animFrom != null && _animTo != null) {
          final p = pos.board[_animTo!];
          if (p != 0) {
            final a = _squareOrigin(_animFrom!, size);
            final b = _squareOrigin(_animTo!, size);
            children.add(AnimatedBuilder(
              animation: _anim,
              builder: (context, child) {
                final t = Curves.easeOutCubic.transform(_anim.value);
                final o = Offset.lerp(a, b, t)!;
                return Positioned(left: o.dx, top: o.dy, width: s, height: s, child: child!);
              },
              child: _PieceImage(asset: pieces.asset(Piece.assetCode(p))),
            ));
          }
        }

        if (legalTargets.isNotEmpty) {
          children.add(Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _DotsPainter(
                  targets: legalTargets,
                  occupied: {for (final t in legalTargets) if (pos.board[t] != 0) t},
                  orientation: widget.orientation,
                  color: theme.moveDot,
                ),
              ),
            ),
          ));
        }

        if (widget.arrows.isNotEmpty) {
          children.add(Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _ArrowPainter(widget.arrows, widget.orientation, theme.arrow),
              ),
            ),
          ));
        }

        if (_dragFrom != null && _dragPos != null) {
          final p = pos.board[_dragFrom!];
          if (p != 0) {
            final big = s * 1.35;
            children.add(Positioned(
              left: _dragPos!.dx - big / 2,
              top: _dragPos!.dy - big * 0.85,
              width: big,
              height: big,
              child: IgnorePointer(child: _PieceImage(asset: pieces.asset(Piece.assetCode(p)))),
            ));
          }
        }

        return ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _onTapUp(d.localPosition, size),
            onPanStart: (d) {
              final sq = _squareAt(d.localPosition, size);
              if (_canMovePiece(sq)) {
                setState(() {
                  _dragFrom = sq;
                  _selected = sq;
                  _dragPos = d.localPosition;
                });
              }
            },
            onPanUpdate: (d) {
              if (_dragFrom != null) setState(() => _dragPos = d.localPosition);
            },
            onPanEnd: (_) {
              final from = _dragFrom;
              final at = _dragPos;
              setState(() {
                _dragFrom = null;
                _dragPos = null;
              });
              if (from != null && at != null) {
                final inside = at.dx >= 0 && at.dy >= 0 && at.dx < size && at.dy < size;
                if (inside) {
                  final to = _squareAt(at, size);
                  if (to != from) _tryMove(from, to, dragged: true);
                }
              }
            },
            onPanCancel: () => setState(() {
              _dragFrom = null;
              _dragPos = null;
            }),
            child: Stack(clipBehavior: Clip.none, children: children),
          ),
        );
      }),
    );
  }
}

class _PieceImage extends StatelessWidget {
  const _PieceImage({required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(1.5),
        child: Image.asset(asset, filterQuality: FilterQuality.medium, gaplessPlayback: true),
      );
}

class _BoardPainter extends CustomPainter {
  _BoardPainter({
    required this.theme,
    required this.orientation,
    required this.lastMove,
    required this.selected,
    required this.checkSquare,
    required this.highlights,
    required this.coordinates,
  });

  final BoardTheme theme;
  final Side orientation;
  final Move? lastMove;
  final int? selected;
  final int? checkSquare;
  final Map<int, Color> highlights;
  final bool coordinates;

  Rect _rect(int sq, double s) {
    final f = Sq.file(sq), r = Sq.rank(sq);
    final col = orientation == Side.white ? f : 7 - f;
    final row = orientation == Side.white ? 7 - r : r;
    return Rect.fromLTWH(col * s, row * s, s, s);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 8;
    final light = Paint()..color = theme.light;
    final dark = Paint()..color = theme.dark;
    for (var sq = 0; sq < 64; sq++) {
      canvas.drawRect(_rect(sq, s), Sq.isLight(sq) ? light : dark);
    }
    if (lastMove != null) {
      final p = Paint()..color = theme.lastMove;
      canvas.drawRect(_rect(lastMove!.from, s), p);
      canvas.drawRect(_rect(lastMove!.to, s), p);
    }
    highlights.forEach((sq, c) => canvas.drawRect(_rect(sq, s), Paint()..color = c));
    if (selected != null) canvas.drawRect(_rect(selected!, s), Paint()..color = theme.selected);
    if (checkSquare != null && checkSquare! >= 0) {
      final r = _rect(checkSquare!, s);
      canvas.drawRect(
        r,
        Paint()
          ..shader = RadialGradient(colors: [
            theme.check.withValues(alpha: 0.95),
            theme.check.withValues(alpha: 0.35),
            theme.check.withValues(alpha: 0),
          ], stops: const [0.0, 0.55, 1.0])
              .createShader(r),
      );
    }
    if (coordinates) {
      for (var i = 0; i < 8; i++) {
        final fileIdx = orientation == Side.white ? i : 7 - i;
        final rankIdx = orientation == Side.white ? 7 - i : i;
        final bottomSq = Sq.at(fileIdx, orientation == Side.white ? 0 : 7);
        final leftSq = Sq.at(orientation == Side.white ? 0 : 7, rankIdx);
        _text(canvas, String.fromCharCode(97 + fileIdx), Offset(i * s + s - s * 0.2, size.height - s * 0.26), s,
            Sq.isLight(bottomSq) ? theme.dark : theme.light);
        _text(canvas, '${rankIdx + 1}', Offset(s * 0.06, i * s + s * 0.04), s,
            Sq.isLight(leftSq) ? theme.dark : theme.light);
      }
    }
  }

  void _text(Canvas c, String t, Offset o, double s, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(color: color, fontSize: s * 0.2, fontWeight: FontWeight.w700, fontFamily: 'Poppins'),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, o);
  }

  @override
  bool shouldRepaint(_BoardPainter o) =>
      o.theme != theme ||
      o.orientation != orientation ||
      o.lastMove != lastMove ||
      o.selected != selected ||
      o.checkSquare != checkSquare ||
      o.highlights != highlights ||
      o.coordinates != coordinates;
}

class _DotsPainter extends CustomPainter {
  _DotsPainter({required this.targets, required this.occupied, required this.orientation, required this.color});

  final Set<int> targets;
  final Set<int> occupied;
  final Side orientation;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 8;
    for (final sq in targets) {
      final f = Sq.file(sq), r = Sq.rank(sq);
      final col = orientation == Side.white ? f : 7 - f;
      final row = orientation == Side.white ? 7 - r : r;
      final c = Offset(col * s + s / 2, row * s + s / 2);
      if (occupied.contains(sq)) {
        canvas.drawCircle(
            c,
            s * 0.46,
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * 0.08);
      } else {
        canvas.drawCircle(c, s * 0.16, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(_DotsPainter o) => o.targets != targets || o.orientation != orientation;
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter(this.arrows, this.orientation, this.defaultColor);

  final List<BoardArrow> arrows;
  final Side orientation;
  final Color defaultColor;

  Offset _center(int sq, double s) {
    final f = Sq.file(sq), r = Sq.rank(sq);
    final col = orientation == Side.white ? f : 7 - f;
    final row = orientation == Side.white ? 7 - r : r;
    return Offset(col * s + s / 2, row * s + s / 2);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 8;
    for (final a in arrows) {
      final color = a.color ?? defaultColor;
      final p1 = _center(a.from, s);
      final p2 = _center(a.to, s);
      final d = p2 - p1;
      final len = d.distance;
      if (len == 0) continue;
      final dir = d / len;
      final head = s * 0.42;
      final end = p2 - dir * head * 0.9;
      final paint = Paint()
        ..color = color
        ..strokeWidth = s * 0.17
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(p1 + dir * s * 0.15, end, paint);
      final perp = Offset(-dir.dy, dir.dx);
      final path = Path()
        ..moveTo(p2.dx - dir.dx * s * 0.08, p2.dy - dir.dy * s * 0.08)
        ..lineTo(end.dx + perp.dx * head * 0.62, end.dy + perp.dy * head * 0.62)
        ..lineTo(end.dx - perp.dx * head * 0.62, end.dy - perp.dy * head * 0.62)
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_ArrowPainter o) => o.arrows != arrows || o.orientation != orientation;
}

/// Small, non-interactive board for previews and lists.
class MiniBoard extends StatelessWidget {
  const MiniBoard({super.key, required this.fen, this.size = 96, this.orientation = Side.white, this.lastMove});

  final String fen;
  final double size;
  final Side orientation;
  final Move? lastMove;

  @override
  Widget build(BuildContext context) {
    final pos = Position.tryParse(fen) ?? Position.initial;
    return SizedBox(
      width: size,
      height: size,
      child: IgnorePointer(
        child: ChessBoardView(
          position: pos,
          orientation: orientation,
          interactive: false,
          lastMove: lastMove,
          showCoordinates: false,
          borderRadius: math.max(6, size / 14),
          animate: false,
        ),
      ),
    );
  }
}
