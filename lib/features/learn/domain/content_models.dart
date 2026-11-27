/// Data models for the bundled curriculum (assets/content/*.json).
library;

List<String> _strings(dynamic v) => v == null ? const [] : List<String>.from(v as List);

class TitledText {
  const TitledText(this.title, this.description);
  final String title;
  final String description;

  static List<TitledText> list(dynamic v) => v == null
      ? const []
      : [for (final e in v as List) TitledText((e as Map)['title'] as String, e['description'] as String)];
}

class QuizQuestion {
  const QuizQuestion({
    required this.question,
    required this.options,
    required this.answer,
    required this.explanation,
    this.fen,
  });

  final String question;
  final List<String> options;
  final int answer;
  final String explanation;
  final String? fen;

  factory QuizQuestion.fromJson(Map j) => QuizQuestion(
        question: j['question'] as String,
        options: _strings(j['options']),
        answer: j['answer'] as int,
        explanation: j['explanation'] as String? ?? '',
        fen: j['fen'] as String?,
      );
}

class FamousGame {
  const FamousGame({
    required this.white,
    required this.black,
    required this.year,
    required this.event,
    required this.result,
    required this.description,
    required this.moves,
  });

  final String white;
  final String black;
  final int year;
  final String event;
  final String result;
  final String description;

  /// SAN moves when the full game is bundled, otherwise empty.
  final List<String> moves;

  bool get playable => moves.isNotEmpty;

  factory FamousGame.fromJson(Map j) => FamousGame(
        white: j['white'] as String,
        black: j['black'] as String,
        year: j['year'] as int,
        event: j['event'] as String? ?? '',
        result: j['result'] as String? ?? '',
        description: j['description'] as String? ?? '',
        moves: _strings(j['san']),
      );
}

class Trap {
  const Trap({required this.name, required this.moves, required this.uci, required this.description});

  final String name;
  final List<String> moves;
  final List<String> uci;
  final String description;

  factory Trap.fromJson(Map j) => Trap(
        name: j['name'] as String,
        moves: _strings(j['san']),
        uci: _strings(j['uci']),
        description: j['description'] as String? ?? '',
      );
}

/// Engine-verified continuation from the end of a gambit's main line all the
/// way to checkmate (the opponent makes natural-looking mistakes).
class MateLine {
  const MateLine({required this.startFen, required this.uci, required this.san, required this.notes, required this.find});

  final String startFen;
  final List<String> uci;
  final List<String> san;
  final List<String> notes;

  /// Owner moves the learner must find (forcing / only moves).
  final List<bool> find;

  static MateLine? fromJson(Map? j) {
    if (j == null) return null;
    return MateLine(
      startFen: j['startFen'] as String,
      uci: _strings(j['uci']),
      san: _strings(j['san']),
      notes: _strings(j['notes']),
      find: List<bool>.from(j['find'] as List? ?? const []),
    );
  }
}

enum OpeningKind { opening, gambit }

class Opening {
  const Opening({
    required this.id,
    required this.name,
    required this.eco,
    required this.kind,
    required this.side,
    required this.level,
    required this.tagline,
    required this.san,
    required this.uci,
    required this.why,
    required this.history,
    required this.concept,
    required this.mainIdeas,
    required this.strategicGoals,
    required this.structures,
    required this.plans,
    required this.mistakes,
    required this.famousGames,
    required this.quiz,
    required this.benefits,
    required this.risks,
    required this.traps,
    required this.counters,
    required this.finalFen,
    this.mateLine,
  });

  final MateLine? mateLine;
  final String id;
  final String name;
  final String eco;
  final OpeningKind kind;

  /// 'white' or 'black': the side that "owns" the opening.
  final String side;
  final int level;
  final String tagline;
  final List<String> san;
  final List<String> uci;
  final List<String> why;
  final String history;
  final String concept;
  final List<String> mainIdeas;
  final List<String> strategicGoals;
  final List<TitledText> structures;
  final List<TitledText> plans;
  final List<TitledText> mistakes;
  final List<FamousGame> famousGames;
  final List<QuizQuestion> quiz;
  final List<String> benefits;
  final List<String> risks;
  final List<Trap> traps;
  final List<String> counters;
  final String finalFen;

  bool get isGambit => kind == OpeningKind.gambit;
  bool get forWhite => side == 'white';

  String get movesText {
    final sb = StringBuffer();
    for (var i = 0; i < san.length; i++) {
      if (i.isEven) sb.write('${i ~/ 2 + 1}. ');
      sb.write('${san[i]} ');
    }
    return sb.toString().trim();
  }

  factory Opening.fromJson(Map j) => Opening(
        id: j['id'] as String,
        name: j['name'] as String,
        eco: j['eco'] as String? ?? '',
        kind: j['kind'] == 'gambit' ? OpeningKind.gambit : OpeningKind.opening,
        side: j['side'] as String? ?? 'white',
        level: j['level'] as int? ?? 1,
        tagline: j['tagline'] as String? ?? '',
        san: _strings(j['san']),
        uci: _strings(j['uci']),
        why: _strings(j['why']),
        history: j['history'] as String? ?? '',
        concept: j['concept'] as String? ?? '',
        mainIdeas: _strings(j['mainIdeas']),
        strategicGoals: _strings(j['strategicGoals']),
        structures: TitledText.list(j['structures']),
        plans: TitledText.list(j['plans']),
        mistakes: TitledText.list(j['mistakes']),
        famousGames: [for (final g in (j['famousGames'] as List? ?? const [])) FamousGame.fromJson(g as Map)],
        quiz: [for (final q in (j['quiz'] as List? ?? const [])) QuizQuestion.fromJson(q as Map)],
        benefits: _strings(j['benefits']),
        risks: _strings(j['risks']),
        traps: [for (final t in (j['traps'] as List? ?? const [])) Trap.fromJson(t as Map)],
        counters: _strings(j['counters']),
        finalFen: j['finalFen'] as String,
        mateLine: MateLine.fromJson(j['mateLine'] as Map?),
      );
}

// ───────────────────────── Lessons ─────────────────────────

sealed class LessonStep {
  const LessonStep();

  factory LessonStep.fromJson(Map j) {
    switch (j['type']) {
      case 'demo':
        return DemoStep(
          title: j['title'] as String? ?? '',
          body: j['body'] as String? ?? '',
          fen: j['fen'] as String,
          moves: _strings(j['moves']),
          notes: _strings(j['notes']),
        );
      case 'find':
        return FindStep(
          title: j['title'] as String? ?? 'Find the best move',
          prompt: j['prompt'] as String? ?? '',
          fen: j['fen'] as String,
          solution: _strings(j['solution']),
          accept: _strings(j['accept']),
          hint: j['hint'] as String? ?? '',
          explanation: j['explanation'] as String? ?? '',
          mistake: j['mistake'] as String? ?? '',
        );
      case 'quiz':
        return QuizStep(QuizQuestion.fromJson(j));
      case 'puzzles':
        return PuzzlesStep(
          title: j['title'] as String? ?? 'Practice',
          category: j['category'] as String,
          count: j['count'] as int? ?? 3,
        );
      default:
        return TextStep(
          title: j['title'] as String? ?? '',
          body: j['body'] as String? ?? '',
          fen: j['fen'] as String?,
          arrows: [for (final a in (j['arrows'] as List? ?? const [])) List<String>.from(a as List)],
          highlights: _strings(j['highlights']),
        );
    }
  }
}

class TextStep extends LessonStep {
  const TextStep({required this.title, required this.body, this.fen, this.arrows = const [], this.highlights = const []});
  final String title;
  final String body;
  final String? fen;
  final List<List<String>> arrows;
  final List<String> highlights;
}

class DemoStep extends LessonStep {
  const DemoStep({required this.title, required this.body, required this.fen, required this.moves, required this.notes});
  final String title;
  final String body;
  final String fen;
  final List<String> moves;
  final List<String> notes;
}

class FindStep extends LessonStep {
  const FindStep({
    required this.title,
    required this.prompt,
    required this.fen,
    required this.solution,
    required this.accept,
    required this.hint,
    required this.explanation,
    required this.mistake,
  });
  final String title;
  final String prompt;
  final String fen;

  /// Alternating moves: solver, reply, solver, …
  final List<String> solution;

  /// Alternative first moves that are also accepted.
  final List<String> accept;
  final String hint;
  final String explanation;
  final String mistake;
}

class QuizStep extends LessonStep {
  const QuizStep(this.quiz);
  final QuizQuestion quiz;
}

class PuzzlesStep extends LessonStep {
  const PuzzlesStep({required this.title, required this.category, required this.count});
  final String title;
  final String category;
  final int count;
}

class Lesson {
  const Lesson({
    required this.id,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.level,
    required this.xp,
    required this.steps,
  });

  final String id;
  final String category;
  final String title;
  final String subtitle;
  final String icon;
  final int level;
  final int xp;
  final List<LessonStep> steps;

  factory Lesson.fromJson(Map j) => Lesson(
        id: j['id'] as String,
        category: j['category'] as String,
        title: j['title'] as String,
        subtitle: j['subtitle'] as String? ?? '',
        icon: j['icon'] as String? ?? 'star',
        level: j['level'] as int? ?? 1,
        xp: j['xp'] as int? ?? 30,
        steps: [for (final s in j['steps'] as List) LessonStep.fromJson(s as Map)],
      );
}

// ───────────────────────── Puzzles ─────────────────────────

class Puzzle {
  const Puzzle({required this.id, required this.category, required this.fen, required this.solution, required this.rating});

  final String id;
  final String category;
  final String fen;
  final List<String> solution;
  final int rating;

  factory Puzzle.fromJson(Map j) => Puzzle(
        id: j['id'] as String,
        category: j['category'] as String,
        fen: j['fen'] as String,
        solution: _strings(j['solution']),
        rating: j['rating'] as int? ?? 1200,
      );
}

class PuzzleCategory {
  const PuzzleCategory(this.id, this.title, this.subtitle, this.icon);
  final String id;
  final String title;
  final String subtitle;
  final String icon;

  static const all = [
    PuzzleCategory('mate1', 'Checkmate in 1', 'Deliver mate in one move', 'flag'),
    PuzzleCategory('mate2', 'Checkmate in 2', 'Force mate in two moves', 'flag2'),
    PuzzleCategory('backRank', 'Back Rank Mates', 'Exploit the trapped king', 'door'),
    PuzzleCategory('tactic', 'Tactical Puzzles', 'Win material by force', 'zap'),
    PuzzleCategory('fork', 'Fork Puzzles', 'Attack two pieces at once', 'fork'),
    PuzzleCategory('pin', 'Pin Puzzles', 'Freeze and win', 'pin'),
    PuzzleCategory('skewer', 'Skewer Puzzles', 'Through the king', 'skewer'),
    PuzzleCategory('discovered', 'Discovered Attacks', 'Unmask hidden attackers', 'eye'),
    PuzzleCategory('deflection', 'Deflection', 'Overload the defender', 'arrow'),
    PuzzleCategory('decoy', 'Decoy', 'Lure pieces to bad squares', 'magnet'),
    PuzzleCategory('attraction', 'Attraction', 'Drag the king out', 'target'),
    PuzzleCategory('clearance', 'Clearance', 'Open the line', 'broom'),
    PuzzleCategory('zwischenzug', 'Zwischenzug', 'The in-between move', 'pause'),
    PuzzleCategory('endgame', 'Endgame Positions', 'Convert with technique', 'pawn'),
  ];

  static PuzzleCategory byId(String id) =>
      all.firstWhere((c) => c.id == id, orElse: () => PuzzleCategory(id, id, '', 'zap'));
}

// ───────────────────────── Master games & Academy ─────────────────────────

class MasterGame {
  const MasterGame({
    required this.id,
    required this.title,
    required this.white,
    required this.black,
    required this.year,
    required this.event,
    required this.result,
    required this.summary,
    required this.san,
    required this.notes,
  });

  final String id;
  final String title;
  final String white;
  final String black;
  final int year;
  final String event;
  final String result;
  final String summary;
  final List<String> san;

  /// Ply (1-based) → comment.
  final Map<int, String> notes;

  factory MasterGame.fromJson(Map j) => MasterGame(
        id: j['id'] as String,
        title: j['title'] as String,
        white: j['white'] as String,
        black: j['black'] as String,
        year: j['year'] as int,
        event: j['event'] as String? ?? '',
        result: j['result'] as String? ?? '',
        summary: j['summary'] as String? ?? '',
        san: _strings(j['san']),
        notes: {
          for (final e in ((j['notes'] as Map?) ?? const {}).entries) int.parse(e.key as String): e.value as String,
        },
      );
}

class AcademyNode {
  const AcademyNode({required this.ref, this.title});

  /// e.g. `lesson:tactic_forks`, `opening:ruy_lopez`, `gambit:evans_gambit`,
  /// `puzzles:mate1`, `play:beginner`, `master:opera`.
  final String ref;
  final String? title;

  String get type => ref.split(':').first;
  String get target => ref.split(':').last;
}

class AcademyUnit {
  const AcademyUnit({required this.id, required this.title, required this.description, required this.nodes});
  final String id;
  final String title;
  final String description;
  final List<AcademyNode> nodes;
}

class AcademyPath {
  const AcademyPath({required this.id, required this.title, required this.subtitle, required this.color, required this.units});

  final String id;
  final String title;
  final String subtitle;
  final int color;
  final List<AcademyUnit> units;

  List<AcademyNode> get allNodes => [for (final u in units) ...u.nodes];

  factory AcademyPath.fromJson(Map j) => AcademyPath(
        id: j['id'] as String,
        title: j['title'] as String,
        subtitle: j['subtitle'] as String? ?? '',
        color: int.parse((j['color'] as String).replaceFirst('#', 'FF'), radix: 16),
        units: [
          for (final u in j['units'] as List)
            AcademyUnit(
              id: (u as Map)['id'] as String,
              title: u['title'] as String,
              description: u['description'] as String? ?? '',
              nodes: [
                for (final n in u['nodes'] as List)
                  AcademyNode(ref: (n as Map)['ref'] as String, title: n['title'] as String?),
              ],
            ),
        ],
      );
}
