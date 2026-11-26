import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/analysis/game_analysis.dart';
import '../../../core/analysis/move_classifier.dart';
import '../../../core/chess/chess_types.dart';
import '../../../core/chess/game.dart';
import '../../../core/engine/engine_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/icons.dart';
import '../../../core/utils/nav.dart';
import '../../../core/widgets/board/chess_board.dart';
import '../../../core/widgets/board/game_widgets.dart';
import '../../../core/widgets/glass.dart';
import '../../learn/data/content_repository.dart';
import '../../learn/domain/content_models.dart';
import '../../learn/presentation/lesson_player_screen.dart';
import '../../play/data/game_repository.dart';
import '../../play/domain/game_record.dart';
import '../../profile/application/profile_controller.dart';
import '../../settings/application/settings_controller.dart';
import '../application/analysis_controller.dart';
import 'analysis_widgets.dart';

class GameAnalysisScreen extends ConsumerStatefulWidget {
  const GameAnalysisScreen({super.key, required this.recordId});

  final String recordId;

  @override
  ConsumerState<GameAnalysisScreen> createState() => _GameAnalysisScreenState();
}

class _GameAnalysisScreenState extends ConsumerState<GameAnalysisScreen> {
  GameRecord? _record;
  ChessGame? _game;
  AnalysisController? _c;
  int _ply = 0;
  Side _orientation = Side.white;

  @override
  void initState() {
    super.initState();
    final repo = ref.read(gameRepositoryProvider);
    _record = repo.byId(widget.recordId);
    if (_record == null) return;
    _game = _record!.toGame();
    _orientation = _record!.playerSide ?? Side.white;
    _c = AnalysisController(
      engine: ref.read(engineServiceProvider),
      game: _game!,
      bookLines: ref.read(contentProvider).bookLines,
      depth: ref.read(settingsProvider).analysisDepth,
      cached: repo.analysisFor(widget.recordId),
      onComplete: (a) {
        repo.saveAnalysis(widget.recordId, a);
        final side = _record!.playerSide;
        if (side != null && _game!.ply >= 20) {
          ref.read(profileProvider.notifier).recordAccuracy(a.accuracyOf(side));
        }
      },
    )..addListener(() {
        if (mounted) setState(() {});
      });
    WidgetsBinding.instance.addPostFrameCallback((_) => _c?.run());
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  void _trainMistakes(GameAnalysis a) {
    final side = _record!.playerSide;
    final errors = a.moves
        .where((m) => (side == null || m.side == side) && (m.cls == MoveClass.mistake || m.cls == MoveClass.blunder || m.isMissedOpportunity))
        .where((m) => m.bestUci != null)
        .take(8)
        .toList();
    if (errors.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No serious mistakes to train — great game!')));
      return;
    }
    final steps = <LessonStep>[
      for (final m in errors)
        FindStep(
          title: 'Move ${m.ply ~/ 2 + 1}: find the improvement',
          prompt: 'In the game ${m.san} was played (${m.cls.label.toLowerCase()}). Find the stronger move.',
          fen: _game!.positions[m.ply].fen,
          solution: [m.bestUci!],
          accept: const [],
          hint: 'Look for forcing moves: checks, captures and threats.',
          explanation: 'Best was ${m.bestSan}${m.bestLine.length > 1 ? ' — ${m.bestLine.take(4).join(' ')}' : ''}.',
          mistake: m.comment,
        ),
    ];
    pushPage(
      context,
      LessonPlayerScreen(
        lesson: Lesson(
          id: 'mistakes_${widget.recordId}',
          category: 'review',
          title: 'Learn from your mistakes',
          subtitle: '',
          icon: 'target',
          level: 2,
          xp: 20,
          steps: steps,
        ),
        completionRef: 'review:${widget.recordId}',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (_record == null || _game == null) {
      return const AppScaffold(
        title: 'Analysis',
        body: EmptyState(icon: Icons.search_off_rounded, title: 'Game not found', message: 'This game is no longer saved.'),
      );
    }
    final c = _c!;
    final a = c.result;
    final g = _game!;
    if (a == null) {
      return AppScaffold(
        title: 'Analyzing…',
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ProgressRing(
                  value: c.progress,
                  size: 120,
                  stroke: 10,
                  child: Text('${(c.progress * 100).round()}%', style: t.headlineSmall),
                ),
                const SizedBox(height: 20),
                Text('Local engine is reviewing every move', style: t.titleMedium, textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text(ref.read(engineServiceProvider).engineName, style: t.bodySmall),
                if (c.error != null) ...[
                  const SizedBox(height: 12),
                  Text(c.error!, style: t.bodySmall?.copyWith(color: AppColors.danger)),
                ],
              ],
            ),
          ),
        ),
      );
    }

    final pos = g.positions[_ply];
    final ma = _ply == 0 ? null : a.moves[_ply - 1];
    final arrows = <BoardArrow>[];
    if (ma != null && ma.bestUci != null && ma.bestUci != ma.uci && ma.cls.isError) {
      final best = Move.fromUci(ma.bestUci!);
      if (best != null) arrows.add(BoardArrow(best.from, best.to, color: AppColors.success.withValues(alpha: 0.85)));
    }
    final markers = <int, Color>{
      for (final m in a.moves)
        if (m.cls == MoveClass.blunder || m.cls == MoveClass.mistake || m.cls == MoveClass.brilliant) m.ply + 1: classColor(m.cls),
    };

    return AppScaffold(
      title: 'Game Review',
      actions: [
        IconButton(onPressed: () => setState(() => _orientation = _orientation.opposite), icon: const Icon(Icons.swap_vert_rounded)),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 40),
        children: [
          _Summary(record: _record!, analysis: a),
          const SizedBox(height: 10),
          GlassCard(
            padding: const EdgeInsets.all(8),
            child: EvalGraph(evals: a.evals, selected: _ply, onSelect: (i) => setState(() => _ply = i), markers: markers),
          ),
          const SizedBox(height: 10),
          ChessBoardView(
            position: pos,
            orientation: _orientation,
            interactive: false,
            lastMove: _ply == 0 ? null : g.moves[_ply - 1].move,
            arrows: arrows,
            highlights: {
              if (ma != null) g.moves[_ply - 1].move.to: classColor(ma.cls).withValues(alpha: 0.45),
            },
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(onPressed: _ply == 0 ? null : () => setState(() => _ply = 0), icon: const Icon(Icons.first_page_rounded)),
              const SizedBox(width: 6),
              IconButton.filledTonal(onPressed: _ply == 0 ? null : () => setState(() => _ply--), icon: const Icon(Icons.chevron_left_rounded)),
              const SizedBox(width: 6),
              IconButton.filled(onPressed: _ply >= g.ply ? null : () => setState(() => _ply++), icon: const Icon(Icons.chevron_right_rounded)),
              const SizedBox(width: 6),
              IconButton.filledTonal(onPressed: _ply >= g.ply ? null : () => setState(() => _ply = g.ply), icon: const Icon(Icons.last_page_rounded)),
            ],
          ),
          const SizedBox(height: 6),
          if (ma != null) _MoveCard(m: ma) else GlassCard(child: Text('Starting position. Tap the arrows or the graph to review each move.', style: t.bodyMedium)),
          const SizedBox(height: 8),
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: MoveStrip(
              sans: g.sanMoves,
              selected: _ply == 0 ? null : _ply - 1,
              onTap: (i) => setState(() => _ply = i + 1),
              decorations: [for (final m in a.moves) m.cls.isError || m.cls == MoveClass.brilliant ? classColor(m.cls) : null],
            ),
          ),
          const SizedBox(height: 12),
          GradientButton(
            label: 'Train your mistakes',
            icon: Icons.fitness_center_rounded,
            gradient: AppColors.warmGradient,
            onPressed: () => _trainMistakes(a),
          ),
          const SectionHeader('Improvement suggestions', subtitle: 'Based on this game'),
          for (final s in a.suggestions) _SuggestionCard(s: s),
          const SizedBox(height: 8),
          Text('Analysis: ${a.engine}, depth ${a.depth}', style: t.labelSmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.record, required this.analysis});
  final GameRecord record;
  final GameAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget acc(Side s, String name) => Expanded(
          child: Column(
            children: [
              ProgressRing(
                value: analysis.accuracyOf(s) / 100,
                size: 76,
                color: s == Side.white ? AppColors.cyan : AppColors.pink,
                color2: AppColors.primary,
                child: Text(analysis.accuracyOf(s).toStringAsFixed(1), style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 6),
              Text(name, style: t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text('Accuracy', style: t.labelSmall),
            ],
          ),
        );
    const rows = [
      MoveClass.brilliant,
      MoveClass.best,
      MoveClass.excellent,
      MoveClass.good,
      MoveClass.book,
      MoveClass.inaccuracy,
      MoveClass.mistake,
      MoveClass.blunder,
    ];
    return GlassCard(
      child: Column(
        children: [
          Row(children: [acc(Side.white, record.white), acc(Side.black, record.black)]),
          const SizedBox(height: 12),
          for (final c in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  SizedBox(width: 30, child: Text('${analysis.count(Side.white, c)}', textAlign: TextAlign.center, style: t.titleSmall)),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(classIcon(c), size: 16, color: classColor(c)),
                        const SizedBox(width: 6),
                        Text(c.label, style: t.bodyMedium?.copyWith(color: classColor(c), fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  SizedBox(width: 30, child: Text('${analysis.count(Side.black, c)}', textAlign: TextAlign.center, style: t.titleSmall)),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                SizedBox(width: 30, child: Text('${analysis.missed(Side.white)}', textAlign: TextAlign.center, style: t.titleSmall)),
                const Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.gps_not_fixed_rounded, size: 16, color: AppColors.pink),
                      SizedBox(width: 6),
                      Text('Missed opportunity', style: TextStyle(color: AppColors.pink, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                SizedBox(width: 30, child: Text('${analysis.missed(Side.black)}', textAlign: TextAlign.center, style: t.titleSmall)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MoveCard extends StatelessWidget {
  const _MoveCard({required this.m});
  final MoveAnalysis m;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final color = classColor(m.cls);
    return GlassCard(
      borderColor: color.withValues(alpha: 0.6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(classIcon(m.cls), size: 16, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text('${m.ply ~/ 2 + 1}${m.side == Side.white ? '.' : '...'} ${m.san} · ${m.cls.label}',
                    style: t.titleMedium?.copyWith(color: color)),
              ),
              Pill(label: m.evalAfter.label, color: AppColors.cyan),
            ],
          ),
          const SizedBox(height: 8),
          Text(m.comment, style: t.bodyMedium?.copyWith(height: 1.45)),
          if (m.isMissedOpportunity) ...[
            const SizedBox(height: 6),
            const Pill(label: 'Missed opportunity', color: AppColors.pink, icon: Icons.gps_not_fixed_rounded),
          ],
        ],
      ),
    );
  }
}

class _SuggestionCard extends ConsumerWidget {
  const _SuggestionCard({required this.s});
  final Suggestion s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final content = ref.watch(contentProvider);
    final lesson = s.lessonRef != null && s.lessonRef!.startsWith('lesson:') ? content.lesson(s.lessonRef!.substring(7)) : null;
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      onTap: lesson == null ? null : () => pushPage(context, LessonPlayerScreen(lesson: lesson, completionRef: s.lessonRef!)),
      child: Row(
        children: [
          IconBadge(icon: iconFor(s.icon), gradient: AppColors.goldGradient, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.title, style: t.titleSmall),
                const SizedBox(height: 2),
                Text(s.body, style: t.bodySmall?.copyWith(height: 1.4)),
                if (lesson != null) ...[
                  const SizedBox(height: 6),
                  Text('Open lesson: ${lesson.title} →', style: t.labelMedium?.copyWith(color: AppColors.cyan)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
