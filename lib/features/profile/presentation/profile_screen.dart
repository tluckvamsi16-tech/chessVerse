import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass.dart';
import '../../learn/data/content_repository.dart';
import '../application/profile_controller.dart';
import '../domain/achievements.dart';
import '../domain/profile.dart';

const avatarIcons = [
  Icons.person_rounded,
  Icons.face_rounded,
  Icons.rocket_launch_rounded,
  Icons.psychology_rounded,
  Icons.bolt_rounded,
  Icons.pets_rounded,
  Icons.castle_rounded,
  Icons.auto_awesome_rounded,
];

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, UserProfile p) async {
    final ctrl = TextEditingController(text: p.name);
    var avatar = p.avatar;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.viewInsetsOf(ctx).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Edit profile', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                decoration: InputDecoration(labelText: 'Name', border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (var i = 0; i < avatarIcons.length; i++)
                    GestureDetector(
                      onTap: () => setS(() => avatar = i),
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          gradient: AppColors.gradientFor(i),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: avatar == i ? Colors.white : Colors.transparent, width: 3),
                        ),
                        child: Icon(avatarIcons[i], color: Colors.white),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              GradientButton(
                label: 'Save',
                onPressed: () {
                  ref.read(profileProvider.notifier)
                    ..setName(ctrl.text)
                    ..setAvatar(avatar);
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(profileProvider);
    final controller = ref.read(profileProvider.notifier);
    final content = ref.watch(contentProvider);
    final t = Theme.of(context).textTheme;

    double frac(Iterable<String> refs) {
      final l = refs.toList();
      return l.isEmpty ? 0 : l.where(p.completed.contains).length / l.length;
    }

    final progress = [
      ('Openings', frac(content.openingAcademy.map((o) => '${o.isGambit ? 'gambit' : 'opening'}:${o.id}')), AppColors.primary),
      ('Gambits', frac(content.gambitAcademy.map((o) => 'gambit:${o.id}')), AppColors.orange),
      ('Tactics', frac(content.lessonsIn('tactics').map((l) => 'lesson:${l.id}')), AppColors.amber),
      ('Endgames', frac(content.lessonsIn('endgames').map((l) => 'lesson:${l.id}')), AppColors.success),
      ('Checkmates', frac(content.lessonsIn('checkmates').map((l) => 'lesson:${l.id}')), AppColors.danger),
      ('Strategy', frac(content.lessonsIn('strategy').map((l) => 'lesson:${l.id}')), AppColors.cyan),
    ];
    final lessonsDone = p.completed.where((c) => c.startsWith('lesson:')).length;
    final unlocked = achievements.where((a) => p.achievements.containsKey(a.id)).length;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
        children: [
          EntranceFade(
            child: GlassCard(
              onTap: () => _edit(context, ref, p),
              child: Row(
                children: [
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(gradient: AppColors.gradientFor(p.avatar), borderRadius: BorderRadius.circular(22)),
                    child: Icon(avatarIcons[p.avatar % avatarIcons.length], color: Colors.white, size: 38),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Flexible(child: Text(p.name, style: t.headlineSmall, overflow: TextOverflow.ellipsis)),
                          const SizedBox(width: 6),
                          const Icon(Icons.edit_rounded, size: 16),
                        ]),
                        Text('Level ${p.level} · ${p.xp} XP', style: t.bodySmall),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(value: p.levelProgress, minHeight: 7),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          EntranceFade(
            index: 1,
            child: Row(
              children: [
                Expanded(child: _RatingCard(title: 'Local Elo', value: p.elo, peak: p.peakElo, history: p.eloHistory, color: AppColors.primary)),
                const SizedBox(width: 10),
                Expanded(
                  child: _RatingCard(
                    title: 'Puzzle rating',
                    value: p.puzzleRating,
                    peak: null,
                    history: const [],
                    color: AppColors.success,
                    footer: '${p.puzzlesSolved} solved',
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader('Games'),
          EntranceFade(
            index: 2,
            child: GlassCard(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _Num('Played', '${p.gamesPlayed}'),
                  _Num('Wins', '${p.wins}', color: AppColors.success),
                  _Num('Losses', '${p.losses}', color: AppColors.danger),
                  _Num('Draws', '${p.draws}', color: AppColors.blue),
                  _Num('Win %', '${(p.winRate * 100).round()}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          EntranceFade(
            index: 3,
            child: GlassCard(
              child: Row(
                children: [
                  const IconBadge(icon: Icons.local_fire_department_rounded, gradient: AppColors.warmGradient),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${p.currentStreak}-day streak', style: t.titleMedium),
                        Text('Longest: ${p.longestStreak} days · ${p.friendGames} games with friends', style: t.bodySmall),
                        const SizedBox(height: 8),
                        _StreakDots(days: p.activeDays.toSet()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SectionHeader('Learning progress', subtitle: '$lessonsDone lessons completed'),
          EntranceFade(
            index: 4,
            child: GlassCard(
              child: Wrap(
                alignment: WrapAlignment.spaceAround,
                runSpacing: 14,
                spacing: 8,
                children: [
                  for (final e in progress)
                    SizedBox(
                      width: 92,
                      child: Column(
                        children: [
                          ProgressRing(
                            value: e.$2,
                            size: 64,
                            color: e.$3,
                            color2: e.$3.withValues(alpha: 0.5),
                            child: Text('${(e.$2 * 100).round()}%', style: t.labelLarge),
                          ),
                          const SizedBox(height: 6),
                          Text(e.$1, style: t.labelMedium),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          SectionHeader('Achievements', subtitle: '$unlocked of ${achievements.length} unlocked'),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 130,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.82,
            ),
            itemCount: achievements.length,
            itemBuilder: (context, i) {
              final a = achievements[i];
              final got = p.achievements.containsKey(a.id);
              final pr = controller.achievementProgress(a);
              return GlassCard(
                padding: const EdgeInsets.all(10),
                borderColor: got ? a.color.withValues(alpha: 0.7) : null,
                onTap: () => showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    icon: Icon(a.icon, color: a.color, size: 42),
                    title: Text(a.title),
                    content: Text('${a.description}\n\nProgress: ${(pr * 100).round()}%', textAlign: TextAlign.center),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Opacity(
                      opacity: got ? 1 : 0.35,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: got ? LinearGradient(colors: [a.color, a.color.withValues(alpha: 0.6)]) : null,
                          color: got ? null : Colors.grey,
                        ),
                        child: Icon(a.icon, color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(a.title, style: t.labelMedium, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    if (!got)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(value: pr, minHeight: 4),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _RatingCard extends StatelessWidget {
  const _RatingCard({required this.title, required this.value, required this.peak, required this.history, required this.color, this.footer});

  final String title;
  final int value;
  final int? peak;
  final List<int> history;
  final Color color;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: t.labelLarge),
          const SizedBox(height: 4),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.toDouble()),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => Text('${v.round()}', style: t.headlineMedium?.copyWith(color: color)),
          ),
          SizedBox(
            height: 34,
            width: double.infinity,
            child: history.length < 2 ? null : CustomPaint(painter: _Spark(history, color)),
          ),
          Text(footer ?? (peak != null ? 'Peak $peak' : ''), style: t.labelSmall),
        ],
      ),
    );
  }
}

class _Spark extends CustomPainter {
  _Spark(this.data, this.color);
  final List<int> data;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final minV = data.reduce((a, b) => a < b ? a : b).toDouble();
    final maxV = data.reduce((a, b) => a > b ? a : b).toDouble();
    final span = (maxV - minV).abs() < 1 ? 1 : maxV - minV;
    final path = Path();
    for (var i = 0; i < data.length; i++) {
      final x = i / (data.length - 1) * size.width;
      final y = size.height - (data[i] - minV) / span * size.height;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_Spark o) => o.data != data;
}

class _Num extends StatelessWidget {
  const _Num(this.label, this.value, {this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(value, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: color)),
        Text(label, style: t.labelSmall),
      ],
    );
  }
}

class _StreakDots extends StatelessWidget {
  const _StreakDots({required this.days});
  final Set<String> days;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Row(
      children: [
        for (var i = 13; i >= 0; i--)
          Expanded(
            child: Container(
              height: 12,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: days.contains(dayKey(now.subtract(Duration(days: i))))
                    ? AppColors.orange
                    : Colors.white.withValues(alpha: 0.1),
              ),
            ),
          ),
      ],
    );
  }
}
