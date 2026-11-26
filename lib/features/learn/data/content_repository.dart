import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/content_models.dart';

/// All bundled curriculum content, loaded once at start-up.
class ContentBundle {
  ContentBundle({
    required this.openings,
    required this.lessons,
    required this.puzzles,
    required this.academy,
    required this.masters,
  })  : _openings = {for (final o in openings) o.id: o},
        _lessons = {for (final l in lessons) l.id: l},
        _masters = {for (final m in masters) m.id: m};

  final List<Opening> openings;
  final List<Lesson> lessons;
  final List<Puzzle> puzzles;
  final List<AcademyPath> academy;
  final List<MasterGame> masters;

  final Map<String, Opening> _openings;
  final Map<String, Lesson> _lessons;
  final Map<String, MasterGame> _masters;

  Opening? opening(String id) => _openings[id];
  Lesson? lesson(String id) => _lessons[id];
  MasterGame? master(String id) => _masters[id];

  /// Openings shown in the Opening Academy (includes the King's and Queen's
  /// Gambits as requested in the curriculum).
  List<Opening> get openingAcademy => [
        ...openings.where((o) => o.kind == OpeningKind.opening),
        ...['kings_gambit', 'queens_gambit'].map((id) => _openings[id]).whereType<Opening>(),
      ]..sort((a, b) => a.level.compareTo(b.level));

  List<Opening> get gambitAcademy => openings.where((o) => o.kind == OpeningKind.gambit).toList();

  List<Lesson> lessonsIn(String category) => lessons.where((l) => l.category == category).toList();

  List<Puzzle> puzzlesIn(String category) {
    final list = puzzles.where((p) => p.category == category).toList();
    list.sort((a, b) => a.rating.compareTo(b.rating));
    return list;
  }

  /// Every opening line as UCI moves (used to detect "book" moves).
  List<List<String>> get bookLines => [
        for (final o in openings) o.uci,
        for (final o in openings)
          for (final t in o.traps) t.uci,
      ];

  /// Human-readable title for an academy node reference.
  String titleFor(AcademyNode n) {
    if (n.title != null) return n.title!;
    switch (n.type) {
      case 'lesson':
        return _lessons[n.target]?.title ?? n.target;
      case 'opening':
      case 'gambit':
        return _openings[n.target]?.name ?? n.target;
      case 'master':
        return _masters[n.target]?.title ?? n.target;
      case 'puzzles':
        return PuzzleCategory.byId(n.target).title;
      case 'play':
        return 'Play a game';
    }
    return n.ref;
  }

  int xpFor(AcademyNode n) {
    switch (n.type) {
      case 'lesson':
        return _lessons[n.target]?.xp ?? 30;
      case 'opening':
      case 'gambit':
        return 40;
      case 'master':
        return 30;
      case 'puzzles':
        return 35;
      case 'play':
        return 60;
    }
    return 20;
  }

  static Future<ContentBundle> load() async {
    Future<List<dynamic>> read(String name) async {
      try {
        return jsonDecode(await rootBundle.loadString('assets/content/$name.json')) as List;
      } catch (_) {
        return const [];
      }
    }

    final results = await Future.wait([
      read('openings'),
      read('lessons'),
      read('puzzles'),
      read('academy'),
      read('masters'),
    ]);
    return ContentBundle(
      openings: [for (final j in results[0]) Opening.fromJson(j as Map)],
      lessons: [for (final j in results[1]) Lesson.fromJson(j as Map)],
      puzzles: [for (final j in results[2]) Puzzle.fromJson(j as Map)],
      academy: [for (final j in results[3]) AcademyPath.fromJson(j as Map)],
      masters: [for (final j in results[4]) MasterGame.fromJson(j as Map)],
    );
  }
}

/// Overridden in main() after [ContentBundle.load].
final contentProvider = Provider<ContentBundle>((ref) {
  throw UnimplementedError('contentProvider must be overridden');
});
