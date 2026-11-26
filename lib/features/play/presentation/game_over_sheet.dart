import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/confetti.dart';
import '../../../core/widgets/glass.dart';

/// Bottom sheet shown when a game ends.
Future<String?> showGameOverSheet(
  BuildContext context, {
  required String title,
  required String reason,
  required bool? won,
  int? eloDelta,
  int? elo,
  bool showRematch = true,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      final t = Theme.of(ctx).textTheme;
      final color = won == null ? AppColors.blue : (won ? AppColors.success : AppColors.danger);
      final icon = won == null
          ? Icons.handshake_rounded
          : (won ? Icons.emoji_events_rounded : Icons.sentiment_dissatisfied_rounded);
      return Stack(
        children: [
          if (won == true) const Positioned.fill(child: IgnorePointer(child: ConfettiBurst())),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.4, end: 1),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.elasticOut,
                  builder: (_, v, child) => Transform.scale(scale: v, child: child),
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [color, color.withValues(alpha: 0.6)]),
                      boxShadow: [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 30)],
                    ),
                    child: Icon(icon, color: Colors.white, size: 44),
                  ),
                ),
                const SizedBox(height: 14),
                Text(title, style: t.headlineSmall),
                const SizedBox(height: 4),
                Text(reason, style: t.bodyMedium),
                if (eloDelta != null) ...[
                  const SizedBox(height: 14),
                  GlassCard(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.trending_up_rounded, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Text('Rating ${elo ?? ''}', style: t.titleMedium),
                        const SizedBox(width: 8),
                        Text(
                          eloDelta >= 0 ? '+$eloDelta' : '$eloDelta',
                          style: t.titleMedium?.copyWith(
                            color: eloDelta >= 0 ? AppColors.success : AppColors.danger,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                GradientButton(
                  label: 'Analyze game',
                  icon: Icons.insights_rounded,
                  onPressed: () => Navigator.pop(ctx, 'analyze'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (showRematch)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.pop(ctx, 'rematch'),
                          icon: const Icon(Icons.replay_rounded),
                          label: const Text('Rematch'),
                        ),
                      ),
                    if (showRematch) const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.pop(ctx, 'close'),
                        icon: const Icon(Icons.visibility_rounded),
                        label: const Text('View board'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}
