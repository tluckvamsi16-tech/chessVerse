import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chess/chess_types.dart';
import '../../../core/chess/position.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/board/chess_board.dart';
import '../../../core/widgets/board/game_widgets.dart';
import '../../../core/widgets/confetti.dart';
import '../../../core/widgets/glass.dart';
import '../../practice/application/puzzle_solver.dart';
import '../../practice/presentation/puzzle_board.dart';
import '../../profile/application/profile_controller.dart';
import '../data/content_repository.dart';
import '../domain/content_models.dart';

/// Plays any [Lesson] step by step with hearts, XP and feedback.
class LessonPlayerScreen extends ConsumerStatefulWidget {
  const LessonPlayerScreen({super.key, required this.lesson, required this.completionRef, this.onCompleted});

  final Lesson lesson;

  /// Progress key recorded on completion, e.g. `lesson:tactic_forks`.
  final String completionRef;
  final VoidCallback? onCompleted;

  @override
  ConsumerState<LessonPlayerScreen> createState() => _LessonPlayerScreenState();
}

class _LessonPlayerScreenState extends ConsumerState<LessonPlayerScreen> {
  static const maxHearts = 5;
  int _step = 0;
  int _hearts = maxHearts;
  int _mistakes = 0;
  int _correct = 0;
  int _graded = 0;
  bool _stepDone = false;

  /// Furthest step reached; steps before it can be revisited freely.
  int _maxReached = 0;
  bool get _reviewing => _step < _maxReached;
  bool _finished = false;

  List<LessonStep> get _steps => widget.lesson.steps;

  void _markDone({bool? correct}) {
    if (_reviewing) {
      setState(() => _stepDone = true);
      return;
    }
    if (correct != null) {
      _graded++;
      if (correct) _correct++;
    }
    setState(() => _stepDone = true);
  }

  void _mistake() {
    HapticFeedback.heavyImpact();
    if (_reviewing) return; // practising an earlier step costs no hearts
    setState(() {
      _mistakes++;
      _hearts = math.max(0, _hearts - 1);
    });
    if (_hearts == 0) _outOfHearts();
  }

  Future<void> _outOfHearts() async {
    final restart = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.heart_broken_rounded, color: AppColors.danger, size: 40),
        title: const Text('Out of hearts'),
        content: const Text('Mistakes are how we learn! Restart the lesson for a perfect score, or keep going to finish it.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep going')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Restart')),
        ],
      ),
    );
    if (restart == true && mounted) {
      setState(() {
        _step = 0;
        _hearts = maxHearts;
        _mistakes = 0;
        _correct = 0;
        _graded = 0;
        _stepDone = false;
        _maxReached = 0;
      });
    }
  }

  void _next() {
    if (_step + 1 >= _steps.length) {
      _finish();
      return;
    }
    setState(() {
      _step++;
      _stepDone = _step < _maxReached;
      if (_step > _maxReached) _maxReached = _step;
    });
  }

  void _back() {
    if (_step == 0) return;
    setState(() {
      if (_step > _maxReached) _maxReached = _step;
      _step--;
      _stepDone = true;
    });
  }

  void _finish() {
    final perfect = _mistakes == 0;
    ref.read(profileProvider.notifier).complete(
          widget.completionRef,
          xp: widget.lesson.xp,
          perfect: perfect,
          quizScore: _graded == 0 ? null : (_correct * 100 ~/ _graded),
        );
    widget.onCompleted?.call();
    setState(() => _finished = true);
  }

  Future<bool> _confirmQuit() async {
    if (_finished || _step == 0) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quit the lesson?'),
        content: const Text('Your progress in this lesson will be lost.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Continue learning')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Quit')),
        ],
      ),
    );
    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) {
      return _LessonComplete(
        lesson: widget.lesson,
        perfect: _mistakes == 0,
        accuracy: _graded == 0 ? 100 : (_correct * 100 ~/ _graded),
        onDone: () => Navigator.pop(context, true),
      );
    }
    final step = _steps[_step];
    final progress = (_step + (_stepDone ? 1 : 0)) / _steps.length;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _confirmQuit()) nav.pop(false);
      },
      child: AppBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () async {
                          final nav = Navigator.of(context);
                          if (await _confirmQuit()) nav.pop(false);
                        },
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(end: progress),
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeOutCubic,
                            builder: (_, v, __) => Stack(
                              children: [
                                Container(height: 10, color: Colors.white.withValues(alpha: 0.08)),
                                FractionallySizedBox(
                                  widthFactor: v.clamp(0.0, 1.0),
                                  child: Container(
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Icon(Icons.favorite_rounded, color: AppColors.danger),
                      const SizedBox(width: 4),
                      Text('$_hearts', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    ],
                  ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 320),
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(begin: const Offset(0.06, 0), end: Offset.zero).animate(a),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey('step$_step'),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        child: _buildStep(step),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Row(
                    children: [
                      if (_step > 0) ...[
                        SizedBox(
                          width: 56,
                          height: 54,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                            onPressed: _back,
                            child: const Icon(Icons.arrow_back_rounded),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: GradientButton(
                          label: _step + 1 >= _steps.length ? 'Finish' : 'Continue',
                          icon: Icons.arrow_forward_rounded,
                          onPressed: _stepDone ? _next : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep(LessonStep step) {
    switch (step) {
      case TextStep():
        if (!_stepDone) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _markDone() : null);
        return TextStepView(step: step);
      case DemoStep():
        return DemoStepView(step: step, onFinished: () => _markDone());
      case FindStep():
        return FindStepView(
          step: step,
          onMistake: _mistake,
          onSolved: (clean) => _markDone(correct: clean),
        );
      case QuizStep():
        return QuizStepView(
          quiz: step.quiz,
          seed: _step,
          onAnswered: (ok) {
            if (!ok) _mistake();
            _markDone(correct: ok);
          },
        );
      case PuzzlesStep():
        return PuzzlesStepView(
          step: step,
          onMistake: _mistake,
          onFinished: () => _markDone(),
        );
    }
  }
}

// ───────────────────────── Step views ─────────────────────────

class _Title extends StatelessWidget {
  const _Title(this.text, {this.kicker});
  final String text;
  final String? kicker;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (kicker != null)
            Text(kicker!.toUpperCase(),
                style: t.labelSmall?.copyWith(color: AppColors.cyan, letterSpacing: 1.2, fontWeight: FontWeight.w800)),
          Text(text, style: t.headlineSmall),
        ],
      ),
    );
  }
}

class TextStepView extends StatelessWidget {
  const TextStepView({super.key, required this.step});
  final TextStep step;

  @override
  Widget build(BuildContext context) {
    final pos = step.fen == null ? null : Position.tryParse(step.fen!);
    final arrows = [
      for (final a in step.arrows)
        if (Sq.parse(a[0]) >= 0 && Sq.parse(a[1]) >= 0) BoardArrow(Sq.parse(a[0]), Sq.parse(a[1])),
    ];
    final hl = {
      for (final h in step.highlights)
        if (Sq.parse(h) >= 0) Sq.parse(h): AppColors.primary.withValues(alpha: 0.45),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Title(step.title, kicker: 'Learn'),
        if (pos != null) ...[
          ChessBoardView(position: pos, interactive: false, arrows: arrows, highlights: hl, orientation: Side.white),
          const SizedBox(height: 14),
        ],
        GlassCard(child: Text(step.body, style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5))),
      ],
    );
  }
}

class DemoStepView extends StatefulWidget {
  const DemoStepView({super.key, required this.step, required this.onFinished});
  final DemoStep step;
  final VoidCallback onFinished;

  @override
  State<DemoStepView> createState() => _DemoStepViewState();
}

class _DemoStepViewState extends State<DemoStepView> {
  late Position _pos = Position.fromFen(widget.step.fen);
  Move? _last;
  int _i = 0;
  late final Side _orientation = Position.fromFen(widget.step.fen).turn;

  void _advance() {
    if (_i >= widget.step.moves.length) return;
    final m = _pos.parseUci(widget.step.moves[_i]);
    if (m == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pos = _pos.play(m);
      _last = m;
      _i++;
    });
    if (_i >= widget.step.moves.length) widget.onFinished();
  }

  void _restart() => setState(() {
        _pos = Position.fromFen(widget.step.fen);
        _last = null;
        _i = 0;
      });

  @override
  Widget build(BuildContext context) {
    final done = _i >= widget.step.moves.length;
    final note = _i == 0 ? widget.step.body : widget.step.notes[_i - 1];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Title(widget.step.title, kicker: 'Watch'),
        ChessBoardView(position: _pos, interactive: false, lastMove: _last, orientation: _orientation),
        const SizedBox(height: 12),
        InfoBanner(icon: Icons.record_voice_over_rounded, color: AppColors.cyan, text: note),
        const SizedBox(height: 12),
        Row(
          children: [
            Text('Move $_i / ${widget.step.moves.length}', style: Theme.of(context).textTheme.labelLarge),
            const Spacer(),
            IconButton(onPressed: _i == 0 ? null : _restart, icon: const Icon(Icons.replay_rounded)),
            FilledButton.icon(
              onPressed: done ? null : _advance,
              icon: const Icon(Icons.skip_next_rounded),
              label: Text(done ? 'Done' : 'Next'),
            ),
          ],
        ),
      ],
    );
  }
}

class FindStepView extends StatefulWidget {
  const FindStepView({super.key, required this.step, required this.onMistake, required this.onSolved});
  final FindStep step;
  final VoidCallback onMistake;
  final ValueChanged<bool> onSolved;

  @override
  State<FindStepView> createState() => _FindStepViewState();
}

class _FindStepViewState extends State<FindStepView> {
  late final PuzzleSolver _s =
      PuzzleSolver(fen: widget.step.fen, solution: widget.step.solution, accept: widget.step.accept)..addListener(_on);
  int _seenMistakes = 0;
  bool _reported = false;

  void _on() {
    if (!mounted) return;
    if (_s.mistakes > _seenMistakes) {
      _seenMistakes = _s.mistakes;
      widget.onMistake();
    }
    if (_s.finished && !_reported) {
      _reported = true;
      widget.onSolved(_s.status == SolveStatus.solved && _s.mistakes == 0);
    }
    setState(() {});
  }

  @override
  void dispose() {
    _s.removeListener(_on);
    _s.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.step;
    final (IconData icon, Color color, String text) = switch (_s.status) {
      SolveStatus.playing when _s.mistakes > 0 => (Icons.psychology_alt_rounded, AppColors.amber, st.mistake),
      SolveStatus.playing => (Icons.touch_app_rounded, AppColors.primary, st.prompt),
      SolveStatus.wrong => (Icons.close_rounded, AppColors.danger, st.mistake),
      SolveStatus.correctStep => (Icons.check_rounded, AppColors.success, 'Good! Now finish the job…'),
      SolveStatus.solved => (Icons.celebration_rounded, AppColors.success, st.explanation),
      SolveStatus.revealed => (Icons.visibility_rounded, AppColors.amber, st.explanation),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Title(st.title, kicker: 'Your move'),
        PuzzleBoardView(solver: _s),
        const SizedBox(height: 12),
        InfoBanner(icon: icon, color: color, text: text),
        if (!_s.finished) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              if (_s.hintShown)
                Expanded(child: Text(st.hint, style: Theme.of(context).textTheme.bodySmall))
              else
                TextButton.icon(onPressed: _s.showHint, icon: const Icon(Icons.lightbulb_outline_rounded), label: const Text('Hint')),
              const Spacer(),
              if (_s.mistakes >= 2)
                TextButton.icon(onPressed: _s.reveal, icon: const Icon(Icons.visibility_outlined), label: const Text('Show me')),
            ],
          ),
        ],
      ],
    );
  }
}

class QuizStepView extends StatefulWidget {
  const QuizStepView({super.key, required this.quiz, required this.onAnswered, this.seed = 0});
  final QuizQuestion quiz;
  final ValueChanged<bool> onAnswered;
  final int seed;

  @override
  State<QuizStepView> createState() => _QuizStepViewState();
}

class _QuizStepViewState extends State<QuizStepView> {
  late final List<int> _order = List.generate(widget.quiz.options.length, (i) => i)
    ..shuffle(math.Random(widget.seed * 31 + widget.quiz.question.length));
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final q = widget.quiz;
    final t = Theme.of(context).textTheme;
    final pos = q.fen == null ? null : Position.tryParse(q.fen!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Title(q.question, kicker: 'Question'),
        if (pos != null) ...[
          Center(child: SizedBox(width: 240, child: ChessBoardView(position: pos, interactive: false))),
          const SizedBox(height: 14),
        ],
        for (final i in _order)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _OptionTile(
              text: q.options[i],
              state: _picked == null
                  ? _OptState.idle
                  : i == q.answer
                      ? _OptState.correct
                      : (i == _picked ? _OptState.wrong : _OptState.dim),
              onTap: _picked != null
                  ? null
                  : () {
                      setState(() => _picked = i);
                      final ok = i == q.answer;
                      ok ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
                      widget.onAnswered(ok);
                    },
            ),
          ),
        if (_picked != null)
          EntranceFade(
            child: InfoBanner(
              icon: _picked == q.answer ? Icons.check_circle_rounded : Icons.info_rounded,
              color: _picked == q.answer ? AppColors.success : AppColors.amber,
              text: '${_picked == q.answer ? 'Correct! ' : 'Not quite. '}${q.explanation}',
            ),
          ),
        if (_picked == null) Text('Tap the best answer.', style: t.bodySmall),
      ],
    );
  }
}

enum _OptState { idle, correct, wrong, dim }

class _OptionTile extends StatelessWidget {
  const _OptionTile({required this.text, required this.state, required this.onTap});
  final String text;
  final _OptState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      _OptState.correct => AppColors.success,
      _OptState.wrong => AppColors.danger,
      _ => null,
    };
    return AnimatedOpacity(
      opacity: state == _OptState.dim ? 0.5 : 1,
      duration: const Duration(milliseconds: 200),
      child: GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        borderColor: color,
        gradient: color == null ? null : LinearGradient(colors: [color.withValues(alpha: 0.3), color.withValues(alpha: 0.1)]),
        child: Row(
          children: [
            Expanded(child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600))),
            if (state == _OptState.correct) const Icon(Icons.check_circle_rounded, color: AppColors.success),
            if (state == _OptState.wrong) const Icon(Icons.cancel_rounded, color: AppColors.danger),
          ],
        ),
      ),
    );
  }
}

class PuzzlesStepView extends ConsumerStatefulWidget {
  const PuzzlesStepView({super.key, required this.step, required this.onMistake, required this.onFinished});
  final PuzzlesStep step;
  final VoidCallback onMistake;
  final VoidCallback onFinished;

  @override
  ConsumerState<PuzzlesStepView> createState() => _PuzzlesStepViewState();
}

class _PuzzlesStepViewState extends ConsumerState<PuzzlesStepView> {
  late final List<Puzzle> _list;
  int _i = 0;
  PuzzleSolver? _s;
  int _seen = 0;
  int _recordedIndex = -1;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    final content = ref.read(contentProvider);
    final solved = ref.read(profileProvider).solvedPuzzles;
    var list = content.puzzlesIn(widget.step.category);
    if (list.length < widget.step.count) list = [...list, ...content.puzzlesIn('tactic')];
    final unsolved = list.where((p) => !solved.contains(p.id)).toList();
    _list = [...unsolved, ...list.where((p) => solved.contains(p.id))].take(widget.step.count).toList();
    if (_list.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onFinished());
      _done = true;
    } else {
      _load();
    }
  }

  void _load() {
    _s?.removeListener(_on);
    _s?.dispose();
    _seen = 0;
    _s = PuzzleSolver(fen: _list[_i].fen, solution: _list[_i].solution)..addListener(_on);
  }

  void _on() {
    if (!mounted) return;
    final s = _s!;
    if (s.mistakes > _seen) {
      _seen = s.mistakes;
      widget.onMistake();
    }
    if (s.finished && _recordedIndex != _i) {
      _recordedIndex = _i;
      if (s.mistakes == 0 && !s.hintShown && s.status == SolveStatus.solved) {
        ref.read(profileProvider.notifier).recordPuzzle(_list[_i], solved: true);
      }
    }
    setState(() {});
  }

  void _nextPuzzle() {
    if (_i + 1 >= _list.length) {
      setState(() => _done = true);
      widget.onFinished();
      return;
    }
    setState(() {
      _i++;
      _load();
    });
  }

  @override
  void dispose() {
    _s?.removeListener(_on);
    _s?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_list.isEmpty) {
      return const _Title('Practice', kicker: 'No puzzles available');
    }
    final s = _s!;
    final cat = PuzzleCategory.byId(_list[_i].category);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Title(widget.step.title, kicker: 'Practice ${_i + 1} / ${_list.length} · ${cat.title}'),
        PuzzleBoardView(solver: s),
        const SizedBox(height: 12),
        InfoBanner(
          icon: s.finished ? Icons.check_circle_rounded : Icons.touch_app_rounded,
          color: s.status == SolveStatus.wrong ? AppColors.danger : (s.finished ? AppColors.success : AppColors.primary),
          text: switch (s.status) {
            SolveStatus.wrong => 'Not that one — look again.',
            SolveStatus.solved => 'Solved!',
            SolveStatus.revealed => 'Study the solution, then continue.',
            SolveStatus.correctStep => 'Correct, keep going…',
            SolveStatus.playing => '${s.solverSide.label} to move — find the strongest continuation.',
          },
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            if (!s.finished) ...[
              TextButton.icon(onPressed: s.showHint, icon: const Icon(Icons.lightbulb_outline_rounded), label: const Text('Hint')),
              TextButton.icon(onPressed: s.reveal, icon: const Icon(Icons.visibility_outlined), label: const Text('Solution')),
            ],
            const Spacer(),
            if (s.finished && !_done)
              FilledButton.icon(
                onPressed: _nextPuzzle,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(_i + 1 >= _list.length ? 'Done' : 'Next'),
              ),
          ],
        ),
      ],
    );
  }
}

class _LessonComplete extends StatelessWidget {
  const _LessonComplete({required this.lesson, required this.perfect, required this.accuracy, required this.onDone});

  final Lesson lesson;
  final bool perfect;
  final int accuracy;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            const Positioned.fill(child: IgnorePointer(child: ConfettiBurst(count: 110))),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Spacer(),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.3, end: 1),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.elasticOut,
                      builder: (_, v, child) => Transform.scale(scale: v, child: child),
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: perfect ? AppColors.goldGradient : AppColors.greenGradient,
                          boxShadow: [BoxShadow(color: AppColors.amber.withValues(alpha: 0.4), blurRadius: 40)],
                        ),
                        child: Icon(perfect ? Icons.workspace_premium_rounded : Icons.check_rounded, size: 64, color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(perfect ? 'Perfect lesson!' : 'Lesson complete!', style: t.headlineMedium),
                    const SizedBox(height: 6),
                    Text(lesson.title, style: t.titleMedium),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        _Stat(label: 'XP earned', value: '+${lesson.xp + (perfect ? 10 : 0)}', color: AppColors.amber, icon: Icons.bolt_rounded),
                        const SizedBox(width: 12),
                        _Stat(label: 'Accuracy', value: '$accuracy%', color: AppColors.success, icon: Icons.gps_fixed_rounded),
                      ],
                    ),
                    const Spacer(),
                    GradientButton(label: 'Continue', icon: Icons.arrow_forward_rounded, onPressed: onDone),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color, required this.icon});
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Expanded(
      child: GlassCard(
        borderColor: color.withValues(alpha: 0.6),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 6),
            Text(value, style: t.headlineSmall?.copyWith(color: color)),
            Text(label, style: t.bodySmall),
          ],
        ),
      ),
    );
  }
}
