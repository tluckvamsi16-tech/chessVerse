import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chess/chess_types.dart';
import '../../../core/chess/game.dart';
import '../../../core/engine/engine.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/nav.dart';
import '../../../core/widgets/board/chess_board.dart';
import '../../../core/widgets/board/game_widgets.dart';
import '../../../core/widgets/glass.dart';
import '../../play/presentation/computer_setup_screen.dart';
import '../../profile/application/profile_controller.dart';
import '../application/opening_lesson_builder.dart';
import '../data/content_repository.dart';
import '../domain/content_models.dart';
import 'lesson_player_screen.dart';
import 'line_trainer_screen.dart';
import 'master_game_screen.dart';
import 'opening_list_screen.dart';

class OpeningDetailScreen extends ConsumerWidget {
  const OpeningDetailScreen({super.key, required this.opening});

  final Opening opening;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = opening;
    final t = Theme.of(context).textTheme;
    final profile = ref.watch(profileProvider);
    final content = ref.watch(contentProvider);
    final done = profile.completed.contains(openingRef(o));
    final quizBest = profile.quizBest['quiz:${o.id}'];
    final tabs = <(String, Widget)>[
      ('Overview', _Overview(o)),
      ('Moves', _MovesExplorer(o)),
      ('Plans', _PlansTab(o)),
      ('Mistakes', _ListTab(items: o.mistakes, icon: Icons.report_gmailerrorred_rounded, color: AppColors.danger)),
      if (o.isGambit) ('Traps', _TrapsTab(o)),
      ('Games', _GamesTab(o)),
      ('Quiz', _QuizTab(o, best: quizBest)),
    ];

    void startLesson() => pushPage(
          context,
          LessonPlayerScreen(lesson: buildOpeningLesson(o, content.openings), completionRef: openingRef(o)),
        );

    return AppScaffold(
      title: o.name,
      body: DefaultTabController(
        length: tabs.length,
        child: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Hero(
                          tag: 'board-${o.id}',
                          child: MiniBoard(fen: o.finalFen, size: 120, orientation: o.forWhite ? Side.white : Side.black),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(spacing: 6, runSpacing: 4, children: [
                                Pill(label: o.eco, color: AppColors.cyan),
                                Pill(label: o.isGambit ? 'Gambit' : 'Opening', color: o.isGambit ? AppColors.orange : AppColors.primary),
                                if (done) const Pill(label: 'Completed', color: AppColors.success, icon: Icons.check_rounded),
                              ]),
                              const SizedBox(height: 8),
                              Text(o.tagline, style: t.bodyMedium),
                              const SizedBox(height: 6),
                              Text(o.movesText, style: t.bodySmall?.copyWith(fontWeight: FontWeight.w600), maxLines: 3, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    GradientButton(
                      label: done ? 'Replay interactive lesson' : 'Start interactive lesson',
                      icon: Icons.school_rounded,
                      onPressed: startLesson,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => pushPage(context, LineTrainerScreen(opening: o)),
                            icon: const Icon(Icons.fitness_center_rounded),
                            label: const Text('Practice board'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => pushPage(
                              context,
                              ComputerSetupScreen(
                                startFen: o.finalFen,
                                title: 'AI practice · ${o.name}',
                                initialLevel: AiLevel.intermediate,
                              ),
                            ),
                            icon: const Icon(Icons.smart_toy_rounded),
                            label: const Text('AI practice'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabHeader(TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                dividerColor: Colors.transparent,
                tabs: [for (final tab in tabs) Tab(text: tab.$1)],
              )),
            ),
          ],
          body: TabBarView(children: [for (final tab in tabs) tab.$2]),
        ),
      ),
    );
  }
}

class _TabHeader extends SliverPersistentHeaderDelegate {
  _TabHeader(this.tabBar);
  final TabBar tabBar;

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => Container(
        color: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.92),
        child: tabBar,
      );

  @override
  bool shouldRebuild(covariant _TabHeader oldDelegate) => false;
}

Widget _bullets(BuildContext context, String title, List<String> items, IconData icon, Color color) {
  final t = Theme.of(context).textTheme;
  return GlassCard(
    margin: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [Icon(icon, color: color), const SizedBox(width: 8), Text(title, style: t.titleMedium)]),
        const SizedBox(height: 10),
        for (final s in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(padding: const EdgeInsets.only(top: 7), child: Icon(Icons.circle, size: 7, color: color)),
                const SizedBox(width: 10),
                Expanded(child: Text(s, style: t.bodyMedium?.copyWith(height: 1.45))),
              ],
            ),
          ),
      ],
    ),
  );
}

class _Overview extends StatelessWidget {
  const _Overview(this.o);
  final Opening o;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      children: [
        GlassCard(
          margin: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [const Icon(Icons.history_edu_rounded, color: AppColors.amber), const SizedBox(width: 8), Text('History', style: t.titleMedium)]),
              const SizedBox(height: 10),
              Text(o.history, style: t.bodyMedium?.copyWith(height: 1.5)),
            ],
          ),
        ),
        if (o.concept.isNotEmpty)
          GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [const Icon(Icons.lightbulb_rounded, color: AppColors.cyan), const SizedBox(width: 8), Text('Main concept', style: t.titleMedium)]),
                const SizedBox(height: 10),
                Text(o.concept, style: t.bodyMedium?.copyWith(height: 1.5)),
              ],
            ),
          ),
        _bullets(context, 'Main ideas', o.mainIdeas, Icons.tips_and_updates_rounded, AppColors.cyan),
        _bullets(context, 'Strategic goals', o.strategicGoals, Icons.flag_circle_rounded, AppColors.primary),
        if (o.benefits.isNotEmpty) _bullets(context, 'Benefits', o.benefits, Icons.thumb_up_alt_rounded, AppColors.success),
        if (o.risks.isNotEmpty) _bullets(context, 'Risks', o.risks, Icons.warning_amber_rounded, AppColors.danger),
        if (o.counters.isNotEmpty) _bullets(context, 'Counter strategies', o.counters, Icons.shield_rounded, AppColors.blue),
      ],
    );
  }
}

class _MovesExplorer extends StatefulWidget {
  const _MovesExplorer(this.o);
  final Opening o;

  @override
  State<_MovesExplorer> createState() => _MovesExplorerState();
}

class _MovesExplorerState extends State<_MovesExplorer> {
  late final ChessGame _game =
      ChessGame.fromMoves([...widget.o.uci, ...?widget.o.mateLine?.uci]);
  int _ply = 0;

  @override
  Widget build(BuildContext context) {
    final o = widget.o;
    final pos = _game.positions[_ply];
    final last = _ply == 0 ? null : _game.moves[_ply - 1].move;
    final text = _ply == 0
        ? 'Step through the main line. Every move comes with the reason it is played.'
        : _ply <= o.san.length
            ? '${(_ply + 1) ~/ 2}${_ply.isOdd ? '.' : '...'} ${o.san[_ply - 1]} — ${o.why[_ply - 1]}'
            : '${(_ply + 1) ~/ 2}${_ply.isOdd ? '.' : '...'} ${o.mateLine!.notes[_ply - o.san.length - 1]}';
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      children: [
        ChessBoardView(position: pos, interactive: false, lastMove: last, orientation: o.forWhite ? Side.white : Side.black),
        const SizedBox(height: 10),
        InfoBanner(icon: Icons.psychology_alt_rounded, color: AppColors.cyan, text: text),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filledTonal(onPressed: _ply == 0 ? null : () => setState(() => _ply = 0), icon: const Icon(Icons.first_page_rounded)),
            const SizedBox(width: 8),
            IconButton.filledTonal(onPressed: _ply == 0 ? null : () => setState(() => _ply--), icon: const Icon(Icons.chevron_left_rounded)),
            const SizedBox(width: 8),
            IconButton.filled(
                onPressed: _ply >= _game.ply ? null : () => setState(() => _ply++), icon: const Icon(Icons.chevron_right_rounded)),
            const SizedBox(width: 8),
            IconButton.filledTonal(
                onPressed: _ply >= _game.ply ? null : () => setState(() => _ply = _game.ply), icon: const Icon(Icons.last_page_rounded)),
          ],
        ),
        const SizedBox(height: 8),
        if (o.mateLine != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              _ply > o.san.length ? 'Attack continues to checkmate' : 'Main line · continues to checkmate',
              style: Theme.of(context).textTheme.labelSmall,
              textAlign: TextAlign.center,
            ),
          ),
        MoveStrip(sans: _game.sanMoves, selected: _ply == 0 ? null : _ply - 1, onTap: (i) => setState(() => _ply = i + 1)),
      ],
    );
  }
}

class _PlansTab extends StatelessWidget {
  const _PlansTab(this.o);
  final Opening o;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      children: [
        Text('Typical structures', style: t.titleMedium),
        const SizedBox(height: 8),
        for (final s in o.structures) _TitledCard(item: s, icon: Icons.account_tree_rounded, color: AppColors.cyan),
        const SizedBox(height: 8),
        Text('Common plans', style: t.titleMedium),
        const SizedBox(height: 8),
        for (final p in o.plans) _TitledCard(item: p, icon: Icons.route_rounded, color: AppColors.primary),
      ],
    );
  }
}

class _TitledCard extends StatelessWidget {
  const _TitledCard({required this.item, required this.icon, required this.color});
  final TitledText item;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: t.titleSmall),
                const SizedBox(height: 4),
                Text(item.description, style: t.bodyMedium?.copyWith(height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ListTab extends StatelessWidget {
  const _ListTab({required this.items, required this.icon, required this.color});
  final List<TitledText> items;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [for (final i in items) _TitledCard(item: i, icon: icon, color: color)],
      );
}

class _TrapsTab extends StatelessWidget {
  const _TrapsTab(this.o);
  final Opening o;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (o.traps.isEmpty) {
      return const EmptyState(icon: Icons.pest_control_rounded, title: 'No famous traps', message: 'This gambit is about long-term pressure rather than quick tricks.');
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      children: [
        for (final trap in o.traps)
          GlassCard(
            margin: const EdgeInsets.only(bottom: 10),
            onTap: () => pushPage(
              context,
              MasterGameScreen(
                game: MasterGame(
                  id: 'trap',
                  title: trap.name,
                  white: o.name,
                  black: 'Trap',
                  year: 0,
                  event: '',
                  result: '',
                  summary: trap.description,
                  san: trap.moves,
                  notes: {trap.moves.length: trap.description},
                ),
                trackCompletion: false,
              ),
            ),
            child: Row(
              children: [
                const IconBadge(icon: Icons.pest_control_rounded),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(trap.name, style: t.titleSmall),
                      const SizedBox(height: 4),
                      Text(trap.description, style: t.bodySmall, maxLines: 3, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                const Icon(Icons.play_circle_outline_rounded),
              ],
            ),
          ),
      ],
    );
  }
}

class _GamesTab extends StatelessWidget {
  const _GamesTab(this.o);
  final Opening o;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      children: [
        for (final g in o.famousGames)
          GlassCard(
            margin: const EdgeInsets.only(bottom: 10),
            onTap: g.playable
                ? () => pushPage(
                      context,
                      MasterGameScreen(
                        game: MasterGame(
                          id: 'famous',
                          title: '${g.white} – ${g.black}',
                          white: g.white,
                          black: g.black,
                          year: g.year,
                          event: g.event,
                          result: g.result,
                          summary: g.description,
                          san: g.moves,
                          notes: const {},
                        ),
                        trackCompletion: false,
                      ),
                    )
                : null,
            child: Row(
              children: [
                const IconBadge(icon: Icons.museum_rounded),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${g.white} – ${g.black}', style: t.titleSmall),
                      Text('${g.event}${g.year > 0 ? ', ${g.year}' : ''}${g.result.isNotEmpty ? ' · ${g.result}' : ''}', style: t.labelSmall),
                      const SizedBox(height: 4),
                      Text(g.description, style: t.bodySmall?.copyWith(height: 1.4)),
                    ],
                  ),
                ),
                if (g.playable) const Icon(Icons.play_circle_fill_rounded, color: AppColors.primary),
              ],
            ),
          ),
      ],
    );
  }
}

class _QuizTab extends ConsumerWidget {
  const _QuizTab(this.o, {this.best});
  final Opening o;
  final int? best;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      children: [
        GlassCard(
          child: Column(
            children: [
              const IconBadge(icon: Icons.quiz_rounded, size: 60),
              const SizedBox(height: 12),
              Text('${o.name} quiz', style: t.titleLarge),
              Text('${o.quiz.length} questions about ideas, plans and typical mistakes.', style: t.bodySmall, textAlign: TextAlign.center),
              if (best != null) ...[
                const SizedBox(height: 8),
                Pill(label: 'Best score: $best%', color: AppColors.success),
              ],
              const SizedBox(height: 16),
              GradientButton(
                label: 'Take the quiz',
                icon: Icons.play_arrow_rounded,
                gradient: AppColors.goldGradient,
                onPressed: () => pushPage(
                  context,
                  LessonPlayerScreen(
                    lesson: Lesson(
                      id: 'quiz_${o.id}',
                      category: 'quiz',
                      title: '${o.name} quiz',
                      subtitle: '',
                      icon: 'book',
                      level: o.level,
                      xp: 15,
                      steps: [for (final q in o.quiz) QuizStep(q)],
                    ),
                    completionRef: 'quiz:${o.id}',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
