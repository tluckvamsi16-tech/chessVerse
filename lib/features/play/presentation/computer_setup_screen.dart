import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chess/chess_types.dart';
import '../../../core/engine/engine.dart';
import '../../../core/engine/engine_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/nav.dart';
import '../../../core/widgets/glass.dart';
import '../../settings/application/settings_controller.dart';
import 'computer_game_screen.dart';

class ComputerSetupScreen extends ConsumerStatefulWidget {
  const ComputerSetupScreen({super.key, this.startFen, this.title, this.initialLevel});

  /// Optional custom start position (e.g. AI practice from an opening).
  final String? startFen;
  final String? title;
  final AiLevel? initialLevel;

  @override
  ConsumerState<ComputerSetupScreen> createState() => _ComputerSetupScreenState();
}

class _ComputerSetupScreenState extends ConsumerState<ComputerSetupScreen> {
  late AiLevel _level = widget.initialLevel ?? AiLevel.beginner;
  int _color = 0; // 0 white, 1 random, 2 black
  bool _assist = true;
  late bool _eval = ref.read(settingsProvider).showEvalBar;

  static const _levelIcons = [
    Icons.child_care_rounded,
    Icons.school_rounded,
    Icons.trending_up_rounded,
    Icons.bolt_rounded,
    Icons.workspace_premium_rounded,
    Icons.whatshot_rounded,
  ];

  void _start() {
    Side side;
    if (_color == 1) {
      side = math.Random().nextBool() ? Side.white : Side.black;
    } else {
      side = _color == 0 ? Side.white : Side.black;
    }
    replacePage(
      context,
      ComputerGameScreen(
        level: _level,
        playerSide: side,
        assist: _assist,
        showEval: _eval,
        startFen: widget.startFen,
        title: widget.title,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final engine = ref.watch(engineServiceProvider);
    return AppScaffold(
      title: widget.title ?? 'Play vs Computer',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text('Choose your opponent', style: t.titleMedium),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.35,
            children: [
              for (final l in AiLevel.values)
                GlassCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () => setState(() => _level = l),
                  borderColor: _level == l ? AppColors.primary : null,
                  gradient: _level == l
                      ? LinearGradient(colors: [
                          AppColors.primary.withValues(alpha: 0.45),
                          AppColors.cyan.withValues(alpha: 0.25),
                        ])
                      : null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          IconBadge(icon: _levelIcons[l.index], size: 34, gradient: AppColors.gradientFor(l.index)),
                          const Spacer(),
                          Text('${l.elo}', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                        ],
                      ),
                      const Spacer(),
                      Text(l.label, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                      Text(l.description, style: t.bodySmall?.copyWith(fontSize: 11), maxLines: 2, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Play as', style: t.titleMedium),
          const SizedBox(height: 10),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('White'), icon: Icon(Icons.circle_outlined)),
              ButtonSegment(value: 1, label: Text('Random'), icon: Icon(Icons.shuffle_rounded)),
              ButtonSegment(value: 2, label: Text('Black'), icon: Icon(Icons.circle)),
            ],
            selected: {_color},
            onSelectionChanged: (s) => setState(() => _color = s.first),
          ),
          const SizedBox(height: 16),
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Column(
              children: [
                SwitchListTile(
                  value: _assist,
                  onChanged: (v) => setState(() => _assist = v),
                  title: const Text('Coach mode'),
                  subtitle: const Text('Hints, best move, threat detection and undo'),
                  secondary: const Icon(Icons.lightbulb_rounded, color: AppColors.amber),
                ),
                SwitchListTile(
                  value: _eval,
                  onChanged: (v) => setState(() => _eval = v),
                  title: const Text('Evaluation bar'),
                  subtitle: const Text('Live engine evaluation while you play'),
                  secondary: const Icon(Icons.equalizer_rounded, color: AppColors.cyan),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.memory_rounded, size: 16, color: t.bodySmall?.color),
              const SizedBox(width: 6),
              Expanded(child: Text('Engine: ${engine.engineName}', style: t.bodySmall)),
            ],
          ),
          const SizedBox(height: 20),
          GradientButton(label: 'Start game', icon: Icons.play_arrow_rounded, onPressed: _start),
        ],
      ),
    );
  }
}
