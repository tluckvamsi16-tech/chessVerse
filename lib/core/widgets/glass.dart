import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/application/settings_controller.dart';
import '../theme/app_colors.dart';

bool isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

/// Pops every pushed screen and returns to the home tabs.
void goHome(BuildContext context) => Navigator.of(context).popUntil((r) => r.isFirst);

/// Premium surface card: calm graphite fill with a hairline border. When
/// "glass effects" are enabled the card becomes subtly translucent.
class GlassCard extends ConsumerWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.radius = 20,
    this.onTap,
    this.gradient,
    this.borderColor,
    this.blur = 14,
    this.opacity,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final Color? borderColor;
  final double blur;
  final double? opacity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = isDark(context);
    final glass = ref.watch(settingsProvider.select((s) => s.glassEffects));
    final fill = dark
        ? AppColors.surfaceDark.withValues(alpha: glass ? (opacity ?? 0.78) : 1)
        : Colors.white.withValues(alpha: glass ? 0.86 : 1);
    Widget content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? fill : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? (dark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.05)),
          width: borderColor != null ? 1.2 : 1,
        ),
        boxShadow: dark
            ? null
            : [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 18, offset: const Offset(0, 6))],
      ),
      child: child,
    );
    if (glass) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur), child: content),
      );
    }
    if (onTap != null) content = PressableScale(onTap: onTap!, child: content);
    return Padding(padding: margin ?? EdgeInsets.zero, child: content);
  }
}

/// Scales its child down slightly while pressed.
class PressableScale extends StatefulWidget {
  const PressableScale({super.key, required this.child, required this.onTap, this.haptic = true});

  final Widget child;
  final VoidCallback onTap;
  final bool haptic;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: () {
        if (widget.haptic) HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _down ? 0.98 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Quiet app background: deep graphite with a faint warm glow at the top.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    return Stack(
      children: [
        Positioned.fill(child: ColoredBox(color: dark ? AppColors.bgDark : AppColors.bgLight)),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -1.15),
                  radius: 1.1,
                  colors: [
                    AppColors.primary.withValues(alpha: dark ? 0.09 : 0.10),
                    AppColors.primary.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Primary call-to-action: champagne gold with dark text.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.gradient = AppColors.brandGradient,
    this.expand = true,
    this.height = 54,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Gradient gradient;
  final bool expand;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final isBrand = gradient == AppColors.brandGradient;
    final fg = isBrand ? AppColors.onPrimary : Colors.white;
    final child = AnimatedOpacity(
      opacity: enabled ? 1 : 0.4,
      duration: const Duration(milliseconds: 200),
      child: Container(
        height: height,
        width: expand ? double.infinity : null,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: enabled
              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 14, offset: const Offset(0, 6))]
              : null,
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[Icon(icon, color: fg, size: 19), const SizedBox(width: 10)],
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 15.5, letterSpacing: 0.1),
              ),
            ),
          ],
        ),
      ),
    );
    if (!enabled) return child;
    return PressableScale(onTap: onPressed!, child: child);
  }
}

/// Icon in a softly tinted rounded tile (tint taken from [gradient]).
class IconBadge extends StatelessWidget {
  const IconBadge({super.key, required this.icon, this.gradient = AppColors.brandGradient, this.size = 42});

  final IconData icon;
  final Gradient gradient;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tint = gradient.colors.first;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: tint.withValues(alpha: 0.18)),
      ),
      child: Icon(icon, color: tint, size: size * 0.5),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 28, 4, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title.toUpperCase(),
                    style: t.labelMedium?.copyWith(letterSpacing: 1.4, fontWeight: FontWeight.w600, color: t.bodySmall?.color)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: t.bodySmall),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Circular progress indicator.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    this.size = 64,
    this.stroke = 6,
    this.color = AppColors.primary,
    this.color2 = AppColors.primaryDeep,
    this.child,
  });

  final double value;
  final double size;
  final double stroke;
  final Color color;
  final Color color2;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1)),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(v, stroke, color, color2, isDark(context)),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v, this.stroke, this.c1, this.c2, this.dark);

  final double v, stroke;
  final Color c1, c2;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(
        r,
        0,
        math.pi * 2,
        false,
        Paint()
          ..color = (dark ? Colors.white : Colors.black).withValues(alpha: 0.07)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke);
    if (v <= 0) return;
    canvas.drawArc(
        r,
        -math.pi / 2,
        math.pi * 2 * v,
        false,
        Paint()
          ..color = c1
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v || o.dark != dark || o.c1 != c1;
}

/// Fades and slides its child in, optionally staggered by [index].
class EntranceFade extends StatelessWidget {
  const EntranceFade({super.key, required this.child, this.index = 0, this.offset = 16});

  final Widget child;
  final int index;
  final double offset;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + 50 * index.clamp(0, 10)),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) {
        final delay = (index.clamp(0, 10) * 0.07);
        final t = ((v - delay) / (1 - delay)).clamp(0.0, 1.0);
        return Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, offset * (1 - t)), child: child),
        );
      },
      child: child,
    );
  }
}

/// Small, quiet label chip.
class Pill extends StatelessWidget {
  const Pill({super.key, required this.label, this.color = AppColors.primary, this.icon});

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 12, color: color), const SizedBox(width: 4)],
          Text(label, style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w600, letterSpacing: 0.1)),
        ],
      ),
    );
  }
}

/// Standard scaffold for pushed screens: background, app bar with a Home
/// shortcut, safe area.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    this.title,
    required this.body,
    this.actions,
    this.bottom,
    this.floating,
    this.showBack = true,
    this.titleWidget,
    this.showHome = true,
  });

  final String? title;
  final Widget? titleWidget;
  final Widget body;
  final List<Widget>? actions;
  final Widget? bottom;
  final Widget? floating;
  final bool showBack;

  /// Shows a Home button that jumps straight back to the main tabs.
  final bool showHome;

  @override
  Widget build(BuildContext context) {
    final canGoHome = showHome && (ModalRoute.of(context)?.isFirst == false);
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: (title == null && titleWidget == null)
            ? null
            : AppBar(
                automaticallyImplyLeading: showBack,
                title: titleWidget ?? Text(title!),
                actions: [
                  ...?actions,
                  if (canGoHome)
                    IconButton(
                      tooltip: 'Home',
                      onPressed: () => goHome(context),
                      icon: const Icon(Icons.home_rounded),
                    ),
                  const SizedBox(width: 4),
                ],
              ),
        body: SafeArea(top: title == null && titleWidget == null, child: body),
        bottomNavigationBar: bottom,
        floatingActionButton: floating,
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.action});

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconBadge(icon: icon, size: 64),
            const SizedBox(height: 20),
            Text(title, style: t.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(message, style: t.bodySmall, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 22), action!],
          ],
        ),
      ),
    );
  }
}
