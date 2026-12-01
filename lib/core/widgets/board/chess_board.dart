import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/settings/application/settings_controller.dart';
import '../../chess/chess_types.dart';
import '../../chess/position.dart';
import '../../theme/board_theme.dart';
import 'board_fx.dart';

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
/// hints, arrows, highlights, move animation, promotion selection, a pulsing
/// check indicator and "you can't move that — your king would be in check"
/// feedback (shake + haptics + red pulse on the piece, king and attacker).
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
    this.borderRadius = 14,
    this.showCoordinates,
    this.animate = true,
    this.rotateBlackPieces = false,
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

  /// Face-to-face mode: draws Black's pieces upside-down so they look upright
  /// to the player sitting on the other side of the phone.
  final bool rotateBlackPieces;

  @override
  ConsumerState<ChessBoardView> createState() => _ChessBoardViewState();
}

class _ChessBoardViewState extends ConsumerState<ChessBoardView> with TickerProviderStateMixin {
  int? _selected;
  int? _dragFrom;
  Offset? _dragPos;
  bool _skipNextAnimation = false;

  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));
  int? _animFrom;
  int? _animTo;

  /// Pulses while the side to move is in check.
  late final AnimationController _checkPulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  /// Illegal-move feedback.
  late final AnimationController _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  late final AnimationController _danger = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));
  int? _shakeSq;
  Set<int> _dangerSquares = const {};

  /// Capture / special-move effects.
  late final AnimationController _fx = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  BoardFx? _fxData;
  BoardFx? _queuedFx;
  int? _pendingVictimSq;
  int _pendingVictim = 0;
  bool _animKnight = false;
  int? _rookFrom;
  int? _rookTo;

  /// Checkmate: the mated king topples over.
  late final AnimationController _topple = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));
  int? _toppleSq;

  @override
  void initState() {
    super.initState();
    _syncCheckPulse();
  }

  void _syncCheckPulse() {
    if (widget.position.inCheck) {
      if (!_checkPulse.isAnimating) _checkPulse.repeat(reverse: true);
    } else {
      _checkPulse.stop();
      _checkPulse.value = 0;
    }
  }

  Offset _screenDir(int from, int to) {
    Offset center(int sq) {
      final f = Sq.file(sq), r = Sq.rank(sq);
      final col = widget.orientation == Side.white ? f : 7 - f;
      final row = widget.orientation == Side.white ? 7 - r : r;
      return Offset(col.toDouble(), row.toDouble());
    }

    final d = center(to) - center(from);
    return d.distance == 0 ? Offset.zero : d / d.distance;
  }

  /// Works out which effect the move deserves and queues it.
  void _queueFx(Position before, Move lm, {required bool startNow}) {
    final mover = before.board[lm.from];
    final kind = Piece.kindOf(mover);
    var victimSq = lm.to;
    var victim = before.board[lm.to];
    FxKind? fxKind;
    var trails = const <(int, int)>[];
    if (victim == 0 && kind == PieceKind.pawn && Sq.file(lm.from) != Sq.file(lm.to)) {
      victimSq = Sq.at(Sq.file(lm.to), Sq.rank(lm.from));
      victim = before.board[victimSq];
      fxKind = FxKind.enPassantGhost;
    } else if (victim != 0) {
      fxKind = BoardFx.forAttacker(kind);
    } else if (lm.promotion != 0) {
      fxKind = FxKind.promotionBeam;
    } else if (kind == PieceKind.king && (Sq.file(lm.from) - Sq.file(lm.to)).abs() == 2) {
      final kingSide = Sq.file(lm.to) == 6;
      final rank = Sq.rank(lm.from);
      fxKind = FxKind.castleTrail;
      trails = [(lm.from, lm.to), (Sq.at(kingSide ? 7 : 0, rank), Sq.at(kingSide ? 5 : 3, rank))];
    }
    if (fxKind == null) {
      if (widget.position.isCheckmate) _startTopple(delayMs: startNow ? 0 : ref.read(settingsProvider).animationMs);
      return;
    }
    _queuedFx = BoardFx(
      kind: fxKind,
      square: victimSq,
      victim: victim,
      direction: _screenDir(lm.from, lm.to),
      intensity: victim == 0 ? 1 : BoardFx.intensityFor(Piece.kindOf(victim)),
      trails: trails,
    );
    if (victim != 0 && victimSq == lm.to) {
      // Keep the victim visible under the attacker until impact.
      _pendingVictimSq = victimSq;
      _pendingVictim = victim;
    } else {
      _pendingVictimSq = null;
      _pendingVictim = 0;
    }
    if (startNow) _startQueuedFx();
  }

  void _startQueuedFx() {
    final fx = _queuedFx;
    if (fx == null) return;
    _queuedFx = null;
    final settings = ref.read(settingsProvider);
    final full = settings.captureEffects >= 2;
    if (settings.haptics && fx.victim != 0) {
      if (fx.intensity >= 2.2) {
        HapticFeedback.heavyImpact();
        if (fx.intensity >= 3) Future.delayed(const Duration(milliseconds: 140), HapticFeedback.heavyImpact);
      } else if (fx.intensity >= 1.6) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.lightImpact();
      }
    }
    setState(() {
      _fxData = fx;
      _pendingVictimSq = null;
      _pendingVictim = 0;
    });
    _fx.duration = Duration(milliseconds: full ? 950 : 560);
    _fx.forward(from: 0).whenComplete(() {
      if (mounted) setState(() => _fxData = null);
    });
    if (widget.position.isCheckmate) _startTopple(delayMs: 250);
  }

  void _startTopple({int delayMs = 0}) {
    final sq = widget.position.kingSquare(widget.position.turn);
    Future.delayed(Duration(milliseconds: delayMs), () {
      if (!mounted || !widget.position.isCheckmate) return;
      setState(() => _toppleSq = sq);
      final full = ref.read(settingsProvider).captureEffects >= 2;
      _topple.duration = Duration(milliseconds: full ? 1300 : 700);
      _topple.forward(from: 0);
      if (ref.read(settingsProvider).haptics) HapticFeedback.heavyImpact();
    });
  }

  @override
  void didUpdateWidget(covariant ChessBoardView old) {
    super.didUpdateWidget(old);
    if (old.position.fen != widget.position.fen) {
      _selected = null;
      _dangerSquares = const {};
      _shakeSq = null;
      _toppleSq = null;
      _topple.value = 0;
      final lm = widget.lastMove;
      final justPlayed = lm != null &&
          (old.position.board[lm.to] != widget.position.board[lm.to] ||
              old.position.board[lm.from] != widget.position.board[lm.from]);
      final settings = ref.read(settingsProvider);
      final effects = widget.animate && justPlayed && lm != old.lastMove && settings.captureEffects > 0;
      var moveAnimating = false;
      if (widget.animate && lm != null && lm != old.lastMove && justPlayed && !_skipNextAnimation) {
        final ms = settings.animationMs;
        if (ms > 0) {
          moveAnimating = true;
          final kind = Piece.kindOf(old.position.board[lm.from]);
          _animKnight = kind == PieceKind.knight && settings.captureEffects > 0;
          _anim.duration = Duration(milliseconds: _animKnight ? (ms * 1.5).round() : ms);
          _animFrom = lm.from;
          _animTo = lm.to;
          if (kind == PieceKind.king && (Sq.file(lm.from) - Sq.file(lm.to)).abs() == 2) {
            final kingSide = Sq.file(lm.to) == 6;
            final rank = Sq.rank(lm.from);
            _rookFrom = Sq.at(kingSide ? 7 : 0, rank);
            _rookTo = Sq.at(kingSide ? 5 : 3, rank);
          } else {
            _rookFrom = _rookTo = null;
          }
          _anim.forward(from: 0).whenComplete(() {
            if (!mounted) return;
            setState(() => _animFrom = _animTo = _rookFrom = _rookTo = null);
            _startQueuedFx();
          });
        }
      }
      if (effects) {
        _queueFx(old.position, lm, startNow: !moveAnimating);
      } else if (widget.position.isCheckmate && widget.animate) {
        _startTopple(delayMs: moveAnimating ? settings.animationMs : 0);
      }
      _skipNextAnimation = false;
      _syncCheckPulse();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    _checkPulse.dispose();
    _shake.dispose();
    _danger.dispose();
    _fx.dispose();
    _topple.dispose();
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

  /// If moving [from]→[to] follows the piece's rules but would leave the king
  /// in check, shows the warning animation and returns true.
  bool _flagIllegal(int from, int to) {
    final pos = widget.position;
    final pseudo = pos.pseudoLegalMoves.where((m) => m.from == from && m.to == to).toList();
    if (pseudo.isEmpty) return false;
    final attackers = pos.kingAttackersAfter(pseudo.first);
    if (attackers.isEmpty) return false;
    _warn(from, {from, pos.kingSquare(pos.turn), ...attackers});
    return true;
  }

  /// Tapping a pinned piece that has no legal move at all.
  bool _flagStuck(int sq) {
    final pos = widget.position;
    if (pos.legalMovesFrom(sq).isNotEmpty) return false;
    final pseudo = pos.pseudoLegalMoves.where((m) => m.from == sq);
    for (final m in pseudo) {
      final attackers = pos.kingAttackersAfter(m);
      if (attackers.isNotEmpty) {
        _warn(sq, {sq, pos.kingSquare(pos.turn), ...attackers});
        return true;
      }
    }
    return false;
  }

  void _warn(int pieceSq, Set<int> squares) {
    if (ref.read(settingsProvider).haptics) {
      HapticFeedback.heavyImpact();
      Future.delayed(const Duration(milliseconds: 120), HapticFeedback.mediumImpact);
    }
    setState(() {
      _selected = null;
      _shakeSq = pieceSq;
      _dangerSquares = squares;
    });
    _shake.forward(from: 0);
    _danger.forward(from: 0).whenComplete(() {
      if (mounted) setState(() => _dangerSquares = const {});
    });
  }

  Future<void> _tryMove(int from, int to, {bool dragged = false}) async {
    final pos = widget.position;
    final candidates = pos.legalMoves.where((m) => m.from == from && m.to == to).toList();
    if (candidates.isEmpty) {
      _flagIllegal(from, to);
      return;
    }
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
      if (!_canMovePiece(sq) && _flagIllegal(sel, sq)) return;
    }
    if (_canMovePiece(sq) && _flagStuck(sq)) return;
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
        final checkSq = pos.inCheck ? pos.kingSquare(pos.turn) : null;

        Widget piece(int p) {
          final img = _PieceImage(asset: pieces.asset(Piece.assetCode(p)));
          if (widget.rotateBlackPieces && Piece.isBlack(p)) {
            return Transform.rotate(angle: math.pi, child: img);
          }
          return img;
        }

        final children = <Widget>[
          Positioned.fill(
            child: CustomPaint(
              painter: _BoardPainter(
                theme: theme,
                orientation: widget.orientation,
                lastMove: settings.highlightLastMove ? widget.lastMove : null,
                selected: from,
                highlights: widget.highlights,
                coordinates: coords,
              ),
            ),
          ),
          if (checkSq != null || _dangerSquares.isNotEmpty)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: Listenable.merge([_checkPulse, _danger]),
                  builder: (context, _) => CustomPaint(
                    painter: _AlertPainter(
                      orientation: widget.orientation,
                      checkSquare: checkSq,
                      checkPulse: _checkPulse.value,
                      danger: _dangerSquares,
                      dangerT: _danger.value,
                      color: theme.check,
                    ),
                  ),
                ),
              ),
            ),
        ];

        if (_pendingVictimSq != null && _pendingVictim != 0) {
          final o = _squareOrigin(_pendingVictimSq!, size);
          children.add(Positioned(left: o.dx, top: o.dy, width: s, height: s, child: piece(_pendingVictim)));
        }
        if (_toppleSq != null) {
          children.add(Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _topple,
                builder: (_, __) => ColoredBox(
                  color: Colors.black.withValues(alpha: 0.38 * Curves.easeOut.transform(_topple.value)),
                ),
              ),
            ),
          ));
        }
        for (var sq = 0; sq < 64; sq++) {
          final p = pos.board[sq];
          if (p == 0) continue;
          if (sq == _dragFrom && _dragPos != null) continue;
          if (sq == _animTo && _animFrom != null) continue;
          if (sq == _rookTo && _rookFrom != null && _animFrom != null) continue;
          if (sq == _toppleSq) {
            final o = _squareOrigin(sq, size);
            final fileCol = o.dx / s;
            final dirSign = fileCol < 3.5 ? -1.0 : 1.0;
            children.add(Positioned(
              left: o.dx,
              top: o.dy,
              width: s,
              height: s,
              child: AnimatedBuilder(
                animation: _topple,
                builder: (context, child) {
                  final v = _topple.value;
                  // Wobble, then fall over with a small bounce.
                  final wobble = v < 0.3 ? math.sin(v / 0.3 * math.pi * 3) * 0.12 * (1 - v / 0.3) : 0.0;
                  final fall = Curves.bounceOut.transform(((v - 0.3) / 0.7).clamp(0.0, 1.0));
                  return Transform.translate(
                    offset: Offset(dirSign * fall * s * 0.18, fall * s * 0.08),
                    child: Transform.rotate(
                      angle: dirSign * (wobble + fall * 1.45),
                      alignment: Alignment.bottomCenter,
                      child: child,
                    ),
                  );
                },
                child: piece(p),
              ),
            ));
            continue;
          }
          final o = _squareOrigin(sq, size);
          Widget w = piece(p);
          if (sq == _shakeSq) {
            w = AnimatedBuilder(
              animation: _shake,
              builder: (context, child) {
                final t = _shake.value;
                final dx = math.sin(t * math.pi * 8) * (1 - t) * s * 0.12;
                return Transform.translate(offset: Offset(dx, 0), child: child);
              },
              child: w,
            );
          }
          children.add(Positioned(left: o.dx, top: o.dy, width: s, height: s, child: w));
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
                var o = Offset.lerp(a, b, t)!;
                var scale = 1.0;
                if (_animKnight) {
                  // The knight leaps in an arc.
                  final lin = Curves.easeInOut.transform(_anim.value);
                  o = Offset.lerp(a, b, lin)! - Offset(0, math.sin(math.pi * lin) * s * 0.7);
                  scale = 1 + 0.25 * math.sin(math.pi * lin);
                }
                return Positioned(
                  left: o.dx,
                  top: o.dy,
                  width: s,
                  height: s,
                  child: Transform.scale(scale: scale, child: child!),
                );
              },
              child: piece(p),
            ));
          }
          if (_rookFrom != null && _rookTo != null) {
            final rp = pos.board[_rookTo!];
            if (rp != 0) {
              final ra = _squareOrigin(_rookFrom!, size);
              final rb = _squareOrigin(_rookTo!, size);
              children.add(AnimatedBuilder(
                animation: _anim,
                builder: (context, child) {
                  final t = Curves.easeOutCubic.transform(_anim.value);
                  final o = Offset.lerp(ra, rb, t)!;
                  return Positioned(left: o.dx, top: o.dy, width: s, height: s, child: child!);
                },
                child: piece(rp),
              ));
            }
          }
        }

        if (_fxData != null) {
          final fx = _fxData!;
          final strength = settings.captureEffects >= 2 ? 1.0 : 0.6;
          children.add(Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _fx,
                builder: (context, _) => Stack(
                  clipBehavior: Clip.none,
                  children: buildFxLayer(
                    fx: fx,
                    t: _fx.value,
                    s: s,
                    rectOf: (sq) => _rectFor(sq, s, widget.orientation),
                    assetOf: (p) => pieces.asset(Piece.assetCode(p)),
                    strength: strength,
                  ),
                ),
              ),
            ),
          ));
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
              child: CustomPaint(painter: _ArrowPainter(widget.arrows, widget.orientation, theme.arrow)),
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
              child: IgnorePointer(child: piece(p)),
            ));
          }
        }

        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 10)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => _onTapUp(d.localPosition, size),
              onPanStart: (d) {
                final sq = _squareAt(d.localPosition, size);
                if (_canMovePiece(sq)) {
                  if (_flagStuck(sq)) return;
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
              child: AnimatedBuilder(
                animation: _fx,
                builder: (context, child) {
                  final fx = _fxData;
                  if (fx == null || fx.kind != FxKind.rookShatter || settings.captureEffects < 2) return child!;
                  final t = _fx.value;
                  final dx = t < 0.45 ? math.sin(t * 70) * (1 - t / 0.45) * s * 0.05 * fx.intensity : 0.0;
                  return Transform.translate(offset: Offset(dx, 0), child: child);
                },
                child: Stack(clipBehavior: Clip.none, children: children),
              ),
            ),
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

Rect _rectFor(int sq, double s, Side orientation) {
  final f = Sq.file(sq), r = Sq.rank(sq);
  final col = orientation == Side.white ? f : 7 - f;
  final row = orientation == Side.white ? 7 - r : r;
  return Rect.fromLTWH(col * s, row * s, s, s);
}

class _BoardPainter extends CustomPainter {
  _BoardPainter({
    required this.theme,
    required this.orientation,
    required this.lastMove,
    required this.selected,
    required this.highlights,
    required this.coordinates,
  });

  final BoardTheme theme;
  final Side orientation;
  final Move? lastMove;
  final int? selected;
  final Map<int, Color> highlights;
  final bool coordinates;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 8;
    final light = Paint()..color = theme.light;
    final dark = Paint()..color = theme.dark;
    for (var sq = 0; sq < 64; sq++) {
      canvas.drawRect(_rectFor(sq, s, orientation), Sq.isLight(sq) ? light : dark);
    }
    if (lastMove != null) {
      final p = Paint()..color = theme.lastMove;
      canvas.drawRect(_rectFor(lastMove!.from, s, orientation), p);
      canvas.drawRect(_rectFor(lastMove!.to, s, orientation), p);
    }
    highlights.forEach((sq, c) => canvas.drawRect(_rectFor(sq, s, orientation), Paint()..color = c));
    if (selected != null) canvas.drawRect(_rectFor(selected!, s, orientation), Paint()..color = theme.selected);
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
        style: TextStyle(color: color, fontSize: s * 0.19, fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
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
      o.highlights != highlights ||
      o.coordinates != coordinates;
}

/// Pulsing red glow for check and the "illegal move" danger wave.
class _AlertPainter extends CustomPainter {
  _AlertPainter({
    required this.orientation,
    required this.checkSquare,
    required this.checkPulse,
    required this.danger,
    required this.dangerT,
    required this.color,
  });

  final Side orientation;
  final int? checkSquare;
  final double checkPulse;
  final Set<int> danger;
  final double dangerT;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 8;
    if (checkSquare != null && checkSquare! >= 0) {
      final r = _rectFor(checkSquare!, s, orientation);
      // Solid red base so check is unmistakable.
      canvas.drawRect(r, Paint()..color = color.withValues(alpha: 0.55 + 0.25 * checkPulse));
      canvas.drawRect(
        r,
        Paint()
          ..shader = RadialGradient(colors: [
            Colors.white.withValues(alpha: 0.0),
            color.withValues(alpha: 0.9),
          ], stops: const [0.25, 1.0])
              .createShader(r),
      );
      // Expanding ring.
      final ring = Paint()
        ..color = color.withValues(alpha: 0.85 * (1 - checkPulse))
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.08;
      canvas.drawCircle(r.center, s * (0.42 + 0.35 * checkPulse), ring);
    }
    if (danger.isNotEmpty) {
      // Two waves ripple out from each involved square.
      for (final sq in danger) {
        final r = _rectFor(sq, s, orientation);
        final fade = (1 - dangerT).clamp(0.0, 1.0);
        canvas.drawRect(r, Paint()..color = color.withValues(alpha: 0.5 * fade));
        for (final offset in const [0.0, 0.35]) {
          final t = ((dangerT - offset) / (1 - offset)).clamp(0.0, 1.0);
          if (t <= 0) continue;
          canvas.drawCircle(
            r.center,
            s * (0.3 + 0.7 * t),
            Paint()
              ..color = color.withValues(alpha: 0.9 * (1 - t))
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * 0.07,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_AlertPainter o) => true;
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
      final c = _rectFor(sq, s, orientation).center;
      if (occupied.contains(sq)) {
        canvas.drawCircle(
            c,
            s * 0.46,
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * 0.08);
      } else {
        canvas.drawCircle(c, s * 0.15, Paint()..color = color);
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

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 8;
    for (final a in arrows) {
      final color = a.color ?? defaultColor;
      final p1 = _rectFor(a.from, s, orientation).center;
      final p2 = _rectFor(a.to, s, orientation).center;
      final d = p2 - p1;
      final len = d.distance;
      if (len == 0) {
        // A single-square "arrow" is drawn as a ring (used for hints).
        canvas.drawCircle(
            p1,
            s * 0.44,
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * 0.08);
        continue;
      }
      final dir = d / len;
      final head = s * 0.42;
      final end = p2 - dir * head * 0.9;
      final paint = Paint()
        ..color = color
        ..strokeWidth = s * 0.16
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
