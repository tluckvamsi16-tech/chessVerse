import 'dart:math' as math;

import '../../../core/chess/position.dart';
import '../domain/content_models.dart';

/// Converts an [Opening] into an interactive, Duolingo-style lesson: the
/// learner watches the opponent's moves, finds their own moves, and is
/// repeatedly asked *why* moves are played.
Lesson buildOpeningLesson(Opening o, List<Opening> all, {int seed = 7}) {
  final rnd = math.Random(seed + o.id.hashCode);
  final ownerIsWhite = o.forWhite;
  final steps = <LessonStep>[];
  final ownerName = ownerIsWhite ? 'White' : 'Black';

  steps.add(TextStep(
    title: o.name,
    body: '${o.tagline}\n\n${o.history}',
    fen: Position.startFen,
  ));
  steps.add(TextStep(
    title: o.isGambit ? 'The concept' : 'The main ideas',
    body: o.isGambit && o.concept.isNotEmpty ? o.concept : o.mainIdeas.map((e) => '• $e').join('\n'),
    fen: o.finalFen,
  ));

  // Distractor pool: explanations from other openings.
  final pool = <String>[
    for (final other in all)
      if (other.id != o.id) ...other.why.where((w) => w.length > 25),
  ];

  var pos = Position.startFen;
  var ownerMoves = 0;
  final pendingDemo = <String>[];
  final pendingNotes = <String>[];
  String demoStart = pos;

  void flushDemo() {
    if (pendingDemo.isEmpty) return;
    steps.add(DemoStep(
      title: pendingDemo.length == 1 ? 'Watch the move' : 'Watch the moves',
      body: 'Tap "Next" to see each move and the idea behind it.',
      fen: demoStart,
      moves: List.of(pendingDemo),
      notes: List.of(pendingNotes),
    ));
    pendingDemo.clear();
    pendingNotes.clear();
  }

  for (var i = 0; i < o.uci.length; i++) {
    final p = Position.fromFen(pos);
    final whiteMove = p.turn.name == 'white';
    final ownerMove = whiteMove == ownerIsWhite;
    final why = i < o.why.length ? o.why[i] : '';
    final san = i < o.san.length ? o.san[i] : o.uci[i];
    final m = p.parseUci(o.uci[i])!;
    final next = p.play(m).fen;

    // The first two plies are shown as a demo to set the scene.
    if (!ownerMove || i < 2) {
      if (pendingDemo.isEmpty) demoStart = pos;
      pendingDemo.add(o.uci[i]);
      pendingNotes.add('$san — $why');
    } else {
      flushDemo();
      ownerMoves++;
      // Every third own move becomes a "why" question instead of a find step.
      if (ownerMoves % 3 == 0 && pool.length >= 3 && why.length > 15) {
        final distract = <String>{};
        while (distract.length < 3) {
          final d = pool[rnd.nextInt(pool.length)];
          if (d != why) distract.add(d);
        }
        steps.add(DemoStep(
          title: 'Next move: $san',
          body: '$ownerName plays $san.',
          fen: pos,
          moves: [o.uci[i]],
          notes: ['$san is played here.'],
        ));
        steps.add(QuizStep(QuizQuestion(
          question: 'Why was $san played?',
          options: [why, ...distract],
          answer: 0,
          explanation: why,
          fen: next,
        )));
      } else {
        steps.add(FindStep(
          title: 'Find the move',
          prompt: '$ownerName to move. What does the ${o.name} play here?',
          fen: pos,
          solution: [o.uci[i]],
          accept: const [],
          hint: 'Hint: ${why.split('.').first}.',
          explanation: '$san! $why',
          mistake: 'That is not the main line. Ask yourself what the opening is trying to achieve: ${o.mainIdeas.isNotEmpty ? o.mainIdeas.first : 'development and the centre'}.',
        ));
      }
    }
    pos = next;
  }
  flushDemo();

  steps.add(TextStep(
    title: 'Strategic goals',
    body: o.strategicGoals.map((e) => '• $e').join('\n'),
    fen: o.finalFen,
  ));
  for (final q in o.quiz) {
    steps.add(QuizStep(q));
  }
  return Lesson(
    id: '${o.isGambit ? 'gambit' : 'opening'}_${o.id}',
    category: o.isGambit ? 'gambits' : 'openings',
    title: o.name,
    subtitle: o.tagline,
    icon: 'book',
    level: o.level,
    xp: 40,
    steps: steps,
  );
}

/// Turns a gambit trap into a short demo lesson step.
DemoStep trapDemo(Trap t) => DemoStep(
      title: t.name,
      body: t.description,
      fen: Position.startFen,
      moves: t.uci,
      notes: [
        for (var i = 0; i < t.moves.length; i++)
          i == t.moves.length - 1 ? '${t.moves[i]} — ${t.description}' : t.moves[i],
      ],
    );
