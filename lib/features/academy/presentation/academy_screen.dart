import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chess/chess_types.dart';
import '../../../core/engine/engine.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/icons.dart';
import '../../../core/utils/nav.dart';
import '../../../core/widgets/glass.dart';
import '../../learn/data/content_repository.dart';
import '../../learn/domain/content_models.dart';
import '../../learn/presentation/lesson_player_screen.dart';
import '../../learn/presentation/master_game_screen.dart';
import '../../learn/presentation/opening_detail_screen.dart';
import '../../play/presentation/computer_game_screen.dart';
import '../../practice/presentation/puzzle_screen.dart';
import '../../profile/application/profile_controller.dart';
import '../../profile/domain/profile.dart';

/// Unlock logic for the roadmap.
class AcademyProgress {
  AcademyProgress(this.paths, this.profile);

  final List<AcademyPath> paths;
  final UserProfile profile;

  double completion(AcademyPath p) {
    final nodes = p.allNodes;
    if (nodes.isEmpty) return 0;
    return nodes.where((n) => profile.completed.contains(n.ref)).length / nodes.length;
  }

  bool pathUnlocked(int index) {
    if (index == 0) return true;
    if (profile.unlockedPaths.contains(paths[index].id)) return true;
    return completion(paths[index - 1]) >= 0.8;
  }

  /// Index (in the path's flattened node list) of the first incomplete node.
  int currentIndex(AcademyPath p) {
    final nodes = p.allNodes;
    for (var i = 0; i < nodes.length; i++) {
      if (!profile.completed.contains(nodes[i].ref)) return i;
    }
    return nodes.length;
  }
}

class AcademyScreen extends ConsumerStatefulWidget {
  const AcademyScreen({super.key});

  @override
  ConsumerState<AcademyScreen> createState() => _AcademyScreenState();
}

class _AcademyScreenState extends ConsumerState<AcademyScreen> {
  int _path = 0;

  Future<void> _openNode(AcademyNode n) async {
    final content = ref.read(contentProvider);
    final profile = ref.read(profileProvider.notifier);
    switch (n.type) {
      case 'lesson':
        final l = content.lesson(n.target);
        if (l != null) await pushPage(context, LessonPlayerScreen(lesson: l, completionRef: n.ref));
      case 'opening':
      case 'gambit':
        final o = content.opening(n.target);
        if (o != null) await pushPage(context, OpeningDetailScreen(opening: o));
      case 'master':
        final m = content.master(n.target);
        if (m != null) await pushPage(context, MasterGameScreen(game: m));
      case 'puzzles':
        await pushPage(
          context,
          PuzzleScreen(
            category: n.target,
            limit: 5,
            onSessionComplete: (solved) {
              if (solved >= 3) {
                profile.complete(n.ref, xp: content.xpFor(n));
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Solve at least 3 of 5 cleanly to complete this drill ($solved/5).')),
                );
              }
            },
          ),
        );
      case 'play':
        final level = AiLevel.values.firstWhere((l) => l.name == n.target, orElse: () => AiLevel.beginner);
        await pushPage(
          context,
          ComputerGameScreen(
            level: level,
            playerSide: Side.white,
            title: 'Boss · ${level.label}',
            onFinished: (score) {
              if (score == 1) profile.complete(n.ref, xp: content.xpFor(n));
            },
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(contentProvider);
    final profile = ref.watch(profileProvider);
    final paths = content.academy;
    if (paths.isEmpty) return const SizedBox.shrink();
    final prog = AcademyProgress(paths, profile);
    final path = paths[_path];
    final unlocked = prog.pathUnlocked(_path);
    final current = prog.currentIndex(path);
    final t = Theme.of(context).textTheme;
    final color = Color(path.color);

    var flatIndex = 0;
    final slivers = <Widget>[];
    for (final unit in path.units) {
      final startIndex = flatIndex;
      slivers.add(SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
          child: GlassCard(
            borderColor: color.withValues(alpha: 0.28),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('UNIT ${path.units.indexOf(unit) + 1}', style: t.labelSmall?.copyWith(letterSpacing: 1.4, fontWeight: FontWeight.w800)),
                      Text(unit.title, style: t.titleLarge),
                      Text(unit.description, style: t.bodySmall),
                    ],
                  ),
                ),
                Text(
                  '${unit.nodes.where((n) => profile.completed.contains(n.ref)).length}/${unit.nodes.length}',
                  style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
      ));
      slivers.add(SliverList.builder(
        itemCount: unit.nodes.length,
        itemBuilder: (context, i) {
          final idx = startIndex + i;
          final node = unit.nodes[i];
          final done = profile.completed.contains(node.ref);
          final isCurrent = unlocked && idx == current;
          final locked = !unlocked || idx > current;
          final offset = math.sin(idx * 0.9) * 0.55;
          return _PathNode(
            title: content.titleFor(node),
            type: node.type,
            icon: _iconForNode(content, node),
            done: done,
            current: isCurrent,
            locked: locked && !done,
            color: color,
            alignX: offset,
            xp: content.xpFor(node),
            onTap: (locked && !done) ? null : () => _openNode(node),
          );
        },
      ));
      flatIndex += unit.nodes.length;
    }

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('Academy', style: t.headlineMedium)),
                      Pill(label: 'Lv ${profile.level}', icon: Icons.bolt_rounded, color: AppColors.amber),
                      const SizedBox(width: 6),
                      Pill(label: '${profile.currentStreak}', icon: Icons.local_fire_department_rounded, color: AppColors.orange),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(value: profile.levelProgress, minHeight: 8),
                  ),
                  const SizedBox(height: 4),
                  Text('${profile.xp} XP · ${profile.xpForNextLevel - profile.xp} XP to level ${profile.level + 1}', style: t.labelSmall),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 92,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: paths.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (context, i) {
                        final p = paths[i];
                        final sel = i == _path;
                        final open = prog.pathUnlocked(i);
                        return SizedBox(
                          width: 200,
                          child: GlassCard(
                            padding: const EdgeInsets.all(12),
                            onTap: () => setState(() => _path = i),
                            borderColor: sel ? Color(p.color) : null,
                            gradient: sel ? LinearGradient(colors: [Color(p.color).withValues(alpha: 0.16), Color(p.color).withValues(alpha: 0.04)]) : null,
                            child: Row(
                              children: [
                                ProgressRing(
                                  value: prog.completion(p),
                                  size: 46,
                                  stroke: 5,
                                  color: Color(p.color),
                                  color2: Color(p.color).withValues(alpha: 0.5),
                                  child: Icon(open ? Icons.route_rounded : Icons.lock_rounded, size: 18),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.title, style: t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                                      Text('${(prog.completion(p) * 100).round()}%', style: t.labelSmall),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(path.subtitle, style: t.bodyMedium),
                  if (!unlocked) ...[
                    const SizedBox(height: 12),
                    GlassCard(
                      borderColor: AppColors.amber.withValues(alpha: 0.6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            const Icon(Icons.lock_rounded, color: AppColors.amber),
                            const SizedBox(width: 8),
                            Expanded(child: Text('Locked', style: t.titleMedium)),
                          ]),
                          const SizedBox(height: 6),
                          Text('Complete 80% of the ${paths[_path - 1].title} to unlock — or jump ahead if you already know the material.',
                              style: t.bodySmall),
                          const SizedBox(height: 10),
                          FilledButton.icon(
                            onPressed: () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: Text('Unlock ${path.title}?'),
                                  content: const Text('You can always go back to earlier paths.'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                    FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Unlock')),
                                  ],
                                ),
                              );
                              if (ok == true) ref.read(profileProvider.notifier).unlockPath(path.id);
                            },
                            icon: const Icon(Icons.lock_open_rounded),
                            label: const Text('Jump ahead'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          ...slivers,
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }

  IconData _iconForNode(ContentBundle content, AcademyNode n) {
    switch (n.type) {
      case 'lesson':
        return iconFor(content.lesson(n.target)?.icon ?? 'star');
      case 'opening':
        return Icons.auto_stories_rounded;
      case 'gambit':
        return Icons.whatshot_rounded;
      case 'puzzles':
        return Icons.extension_rounded;
      case 'play':
        return Icons.sports_martial_arts_rounded;
      case 'master':
        return Icons.museum_rounded;
    }
    return Icons.star_rounded;
  }
}

class _PathNode extends StatefulWidget {
  const _PathNode({
    required this.title,
    required this.type,
    required this.icon,
    required this.done,
    required this.current,
    required this.locked,
    required this.color,
    required this.alignX,
    required this.xp,
    required this.onTap,
  });

  final String title;
  final String type;
  final IconData icon;
  final bool done;
  final bool current;
  final bool locked;
  final Color color;
  final double alignX;
  final int xp;
  final VoidCallback? onTap;

  @override
  State<_PathNode> createState() => _PathNodeState();
}

class _PathNodeState extends State<_PathNode> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void initState() {
    super.initState();
    if (widget.current) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _PathNode old) {
    super.didUpdateWidget(old);
    if (widget.current && !_pulse.isAnimating) _pulse.repeat(reverse: true);
    if (!widget.current && _pulse.isAnimating) _pulse.stop();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final gradient = widget.done
        ? AppColors.brandGradient
        : widget.locked
            ? const LinearGradient(colors: [Color(0xFF26282E), Color(0xFF1E2025)])
            : LinearGradient(colors: [widget.color, Color.lerp(widget.color, Colors.black, 0.3)!]);
    final size = widget.current ? 78.0 : 66.0;
    final label = switch (widget.type) {
      'opening' => 'Opening',
      'gambit' => 'Gambit',
      'puzzles' => 'Drill',
      'play' => 'Boss game',
      'master' => 'Master game',
      _ => 'Lesson',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Align(
        alignment: Alignment(widget.alignX, 0),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Column(
            children: [
              AnimatedBuilder(
                animation: _pulse,
                builder: (context, child) => Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: gradient,
                    boxShadow: [
                      if (!widget.locked)
                        BoxShadow(
                          color: (widget.done ? AppColors.primary : widget.color)
                              .withValues(alpha: widget.current ? 0.35 + 0.35 * _pulse.value : 0.25),
                          blurRadius: widget.current ? 18 + 14 * _pulse.value : 12,
                          spreadRadius: widget.current ? 2 + 4 * _pulse.value : 0,
                        ),
                    ],
                    border: Border.all(
                      color: widget.current ? AppColors.primary : Colors.white.withValues(alpha: 0.10),
                      width: widget.current ? 3 : 1.5,
                    ),
                  ),
                  child: child,
                ),
                child: Icon(
                  widget.done ? Icons.check_rounded : (widget.locked ? Icons.lock_rounded : widget.icon),
                  color: widget.done
                      ? AppColors.onPrimary
                      : (widget.locked ? Colors.white.withValues(alpha: 0.35) : Colors.white),
                  size: widget.current ? 34 : 28,
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: 170,
                child: Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: t.labelLarge?.copyWith(color: widget.locked ? t.labelLarge?.color?.withValues(alpha: 0.5) : null),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(widget.current ? 'START · +${widget.xp} XP' : label,
                  style: t.labelSmall?.copyWith(
                    color: widget.current ? AppColors.amber : t.labelSmall?.color?.withValues(alpha: 0.6),
                    fontWeight: widget.current ? FontWeight.w800 : null,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}
