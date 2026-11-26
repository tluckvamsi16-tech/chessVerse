import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/settings/application/settings_controller.dart';
import '../../chess/chess_types.dart';
import '../../chess/position.dart';
import '../../engine/engine.dart';
import '../../theme/app_colors.dart';
import '../../utils/nav.dart';
import '../glass.dart';

/// Pieces captured from [side] (i.e. missing compared with the start set),
/// assuming no promotions; plus the material difference for display.
({List<int> lost, int advantage}) capturedInfo(Position pos, Side side) {
  const start = {PieceKind.pawn: 8, PieceKind.knight: 2, PieceKind.bishop: 2, PieceKind.rook: 2, PieceKind.queen: 1};
  final counts = <int, int>{};
  for (final p in pos.board) {
    if (p != 0 && Piece.sideOf(p) == side) counts[Piece.kindOf(p)] = (counts[Piece.kindOf(p)] ?? 0) + 1;
  }
  final lost = <int>[];
  for (final e in start.entries) {
    final missing = e.value - (counts[e.key] ?? 0);
    for (var i = 0; i < missing; i++) {
      lost.add(Piece.make(side, e.key));
    }
  }
  final bal = pos.materialBalance;
  final adv = side == Side.white ? -bal : bal; // advantage of the capturer
  return (lost: lost, advantage: adv);
}

class PlayerBar extends ConsumerWidget {
  const PlayerBar({
    super.key,
    required this.name,
    required this.side,
    required this.position,
    this.subtitle,
    this.clock,
    this.clockActive = false,
    this.thinking = false,
    this.isTurn = false,
    this.avatarIcon = Icons.person_rounded,
    this.gradient = AppColors.brandGradient,
  });

  final String name;
  final String? subtitle;
  final Side side;
  final Position position;
  final Duration? clock;
  final bool clockActive;
  final bool thinking;
  final bool isTurn;
  final IconData avatarIcon;
  final Gradient gradient;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final set = ref.watch(pieceSetProvider);
    // Pieces this player has captured = opponent's lost pieces.
    final info = capturedInfo(position, side.opposite);
    final t = Theme.of(context).textTheme;
    final low = clock != null && clock!.inSeconds < 30;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: isTurn ? AppColors.primary.withValues(alpha: 0.16) : Colors.transparent,
        border: Border.all(color: isTurn ? AppColors.primary.withValues(alpha: 0.5) : Colors.transparent),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(13)),
            child: Icon(avatarIcon, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(child: Text(name, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
                    if (subtitle != null) ...[
                      const SizedBox(width: 6),
                      Text(subtitle!, style: t.bodySmall?.copyWith(color: t.bodySmall?.color?.withValues(alpha: 0.6))),
                    ],
                    if (thinking) ...[
                      const SizedBox(width: 8),
                      const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2)),
                    ],
                  ],
                ),
                SizedBox(
                  height: 18,
                  child: Row(
                    children: [
                      for (final p in info.lost.take(15))
                        Image.asset(set.asset(Piece.assetCode(p)), width: 15, height: 15),
                      if (info.advantage > 0)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Text('+${info.advantage}', style: t.labelSmall),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (clock != null)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: clockActive
                    ? (low ? AppColors.danger : Colors.white)
                    : (isDark(context) ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06)),
              ),
              child: Text(
                formatDuration(clock!),
                style: TextStyle(
                  fontFeatures: const [FontFeature.tabularFigures()],
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: clockActive ? (low ? Colors.white : Colors.black) : null,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Horizontal scrolling list of moves.
class MoveStrip extends StatefulWidget {
  const MoveStrip({super.key, required this.sans, this.selected, this.onTap, this.decorations});

  final List<String> sans;
  final int? selected;
  final ValueChanged<int>? onTap;

  /// Optional per-move colour (e.g. classification).
  final List<Color?>? decorations;

  @override
  State<MoveStrip> createState() => _MoveStripState();
}

class _MoveStripState extends State<MoveStrip> {
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(covariant MoveStrip old) {
    super.didUpdateWidget(old);
    if (widget.sans.length != old.sans.length || widget.selected != old.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scroll.hasClients) return;
        final target = widget.selected == null || widget.selected == widget.sans.length - 1
            ? _scroll.position.maxScrollExtent
            : (widget.selected! * 52.0).clamp(0.0, _scroll.position.maxScrollExtent);
        _scroll.animateTo(target, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sans.isEmpty) {
      return SizedBox(
        height: 36,
        child: Center(child: Text('No moves yet', style: Theme.of(context).textTheme.bodySmall)),
      );
    }
    return SizedBox(
      height: 36,
      child: ListView.builder(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        itemCount: widget.sans.length,
        itemBuilder: (context, i) {
          final sel = widget.selected == i;
          final deco = widget.decorations != null && i < widget.decorations!.length ? widget.decorations![i] : null;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
            child: Row(
              children: [
                if (i.isEven)
                  Padding(
                    padding: const EdgeInsets.only(right: 2, left: 4),
                    child: Text('${i ~/ 2 + 1}.', style: Theme.of(context).textTheme.labelSmall),
                  ),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: widget.onTap == null ? null : () => widget.onTap!(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: sel ? AppColors.primary : (deco?.withValues(alpha: 0.22)),
                    ),
                    child: Text(
                      widget.sans[i],
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: sel ? Colors.white : deco,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Vertical evaluation bar (White at the bottom when [flipped] is false).
class EvalBar extends StatelessWidget {
  const EvalBar({super.key, required this.score, this.flipped = false, this.width = 14});

  final EngineScore? score;
  final bool flipped;
  final double width;

  @override
  Widget build(BuildContext context) {
    final pawns = score?.pawns ?? 0;
    // Map to 0..1 white share with a soft curve.
    final white = (0.5 + 0.5 * (2 / (1 + math.exp(-pawns * 0.55)) - 1)).clamp(0.03, 0.97);
    return ClipRRect(
      borderRadius: BorderRadius.circular(width / 2),
      child: SizedBox(
        width: width,
        child: LayoutBuilder(builder: (context, c) {
          final h = c.maxHeight;
          final whiteH = h * white;
          return Stack(
            children: [
              Container(color: const Color(0xFF1E1E26)),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
                left: 0,
                right: 0,
                top: flipped ? 0 : h - whiteH,
                height: whiteH,
                child: Container(color: const Color(0xFFF2F2F2)),
              ),
            ],
          );
        }),
      ),
    );
  }
}

/// A row of round action buttons used under the board.
class BoardAction {
  const BoardAction(this.icon, this.label, this.onTap, {this.active = false, this.color});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool active;
  final Color? color;
}

class BoardActionBar extends StatelessWidget {
  const BoardActionBar({super.key, required this.actions});

  final List<BoardAction> actions;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      radius: 20,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final a in actions)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: a.onTap,
                child: Opacity(
                  opacity: a.onTap == null ? 0.4 : 1,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: a.active ? (a.color ?? AppColors.primary) : Colors.transparent,
                          ),
                          child: Icon(a.icon, size: 21, color: a.active ? Colors.white : a.color),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          child: Text(a.label, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Info banner shown above/below the board (hints, threats, feedback).
class InfoBanner extends StatelessWidget {
  const InfoBanner({super.key, required this.icon, required this.text, this.color = AppColors.primary, this.onClose});

  final IconData icon;
  final String text;
  final Color color;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: Container(
        key: ValueKey(text),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5))),
            if (onClose != null)
              GestureDetector(onTap: onClose, child: Icon(Icons.close_rounded, size: 18, color: color)),
          ],
        ),
      ),
    );
  }
}
