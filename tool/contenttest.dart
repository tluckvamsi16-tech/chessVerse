// ignore_for_file: avoid_print
// Validates bundled content with the app's own chess core:
//   dart run tool/contenttest.dart
import 'dart:convert';
import 'dart:io';

import 'package:chessverse/core/chess/game.dart';
import 'package:chessverse/core/chess/position.dart';
import 'package:chessverse/features/learn/application/opening_lesson_builder.dart';
import 'package:chessverse/features/learn/domain/content_models.dart';

var failures = 0;
void fail(String m) {
  failures++;
  stderr.writeln('FAIL: $m');
}

List<dynamic> load(String n) => jsonDecode(File('assets/content/$n.json').readAsStringSync()) as List;

void checkMoves(String tag, String fen, List<String> uci) {
  var p = Position.fromFen(fen);
  for (final u in uci) {
    final m = p.parseUci(u);
    if (m == null) {
      fail('$tag: illegal $u in ${p.fen}');
      return;
    }
    p = p.play(m);
  }
}

void checkLesson(Lesson l) {
  for (var i = 0; i < l.steps.length; i++) {
    final s = l.steps[i];
    final tag = '${l.id}#$i';
    switch (s) {
      case TextStep(fen: final f?):
        if (Position.tryParse(f) == null) fail('$tag bad fen $f');
      case DemoStep():
        checkMoves(tag, s.fen, s.moves);
        if (s.moves.length != s.notes.length) fail('$tag notes mismatch');
      case FindStep():
        checkMoves(tag, s.fen, s.solution);
        for (final a in s.accept) {
          checkMoves('$tag accept', s.fen, [a]);
        }
      case QuizStep():
        if (s.quiz.answer >= s.quiz.options.length) fail('$tag answer index');
      default:
    }
  }
}

void main() {
  final openings = [for (final j in load('openings')) Opening.fromJson(j as Map)];
  final lessons = [for (final j in load('lessons')) Lesson.fromJson(j as Map)];
  final puzzles = [for (final j in load('puzzles')) Puzzle.fromJson(j as Map)];
  final masters = [for (final j in load('masters')) MasterGame.fromJson(j as Map)];
  final academy = [for (final j in load('academy')) AcademyPath.fromJson(j as Map)];
  print('openings ${openings.length}, lessons ${lessons.length}, puzzles ${puzzles.length}, masters ${masters.length}, paths ${academy.length}');

  for (final o in openings) {
    final g = ChessGame.fromMoves(o.san);
    if (g.ply != o.san.length) fail('${o.id} SAN replay stopped at ${g.ply}');
    if (g.position.fen.split(' ').take(4).join(' ') != o.finalFen.split(' ').take(4).join(' ')) {
      fail('${o.id} final fen ${g.position.fen} vs ${o.finalFen}');
    }
    for (final t in o.traps) {
      final tg = ChessGame.fromMoves(t.moves);
      if (tg.ply != t.moves.length) fail('${o.id} trap ${t.name}');
    }
    for (final fg in o.famousGames.where((x) => x.playable)) {
      final gg = ChessGame.fromMoves(fg.moves);
      if (gg.ply != fg.moves.length) fail('${o.id} famous game replay');
    }
    final lesson = buildOpeningLesson(o, openings);
    checkLesson(lesson);
  }
  for (final l in lessons) {
    checkLesson(l);
  }
  for (final p in puzzles) {
    checkMoves(p.id, p.fen, p.solution);
  }
  for (final m in masters) {
    final g = ChessGame.fromMoves(m.san);
    if (!g.position.isCheckmate) fail('${m.id} should end in mate');
  }
  final ids = {for (final l in lessons) 'lesson:${l.id}'} ..addAll(openings.map((o) => '${o.isGambit ? 'gambit' : 'opening'}:${o.id}'))
    ..addAll(masters.map((m) => 'master:${m.id}'));
  for (final p in academy) {
    for (final n in p.allNodes) {
      if (['lesson', 'opening', 'gambit', 'master'].contains(n.type) && !ids.contains(n.ref)) fail('academy ref ${n.ref}');
      if (n.type == 'puzzles' && !puzzles.any((x) => x.category == n.target)) fail('academy puzzles ${n.ref}');
    }
  }
  print(failures == 0 ? 'ALL CONTENT OK' : '$failures failures');
  exitCode = failures == 0 ? 0 : 1;
}
