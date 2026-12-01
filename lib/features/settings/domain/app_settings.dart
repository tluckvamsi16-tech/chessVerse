import 'package:flutter/material.dart';

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.dark,
    this.boardTheme = 'slate',
    this.pieceSet = 'cburnett',
    this.showCoordinates = true,
    this.showLegalMoves = true,
    this.highlightLastMove = true,
    this.animationMs = 220,
    this.haptics = true,
    this.sounds = true,
    this.autoQueen = false,
    this.analysisDepth = 14,
    this.showEvalBar = true,
    this.pnpAutoFlip = true,
    this.pnpHandoffScreen = false,
    this.glassEffects = false,
    this.captureEffects = 2,
  });

  final ThemeMode themeMode;
  final String boardTheme;
  final String pieceSet;
  final bool showCoordinates;
  final bool showLegalMoves;
  final bool highlightLastMove;
  final int animationMs;
  final bool haptics;
  final bool sounds;
  final bool autoQueen;
  final int analysisDepth;
  final bool showEvalBar;
  final bool pnpAutoFlip;
  final bool pnpHandoffScreen;
  final bool glassEffects;

  /// 0 = off, 1 = subtle, 2 = full capture & special-move animations.
  final int captureEffects;

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? boardTheme,
    String? pieceSet,
    bool? showCoordinates,
    bool? showLegalMoves,
    bool? highlightLastMove,
    int? animationMs,
    bool? haptics,
    bool? sounds,
    bool? autoQueen,
    int? analysisDepth,
    bool? showEvalBar,
    bool? pnpAutoFlip,
    bool? pnpHandoffScreen,
    bool? glassEffects,
    int? captureEffects,
  }) =>
      AppSettings(
        themeMode: themeMode ?? this.themeMode,
        boardTheme: boardTheme ?? this.boardTheme,
        pieceSet: pieceSet ?? this.pieceSet,
        showCoordinates: showCoordinates ?? this.showCoordinates,
        showLegalMoves: showLegalMoves ?? this.showLegalMoves,
        highlightLastMove: highlightLastMove ?? this.highlightLastMove,
        animationMs: animationMs ?? this.animationMs,
        haptics: haptics ?? this.haptics,
        sounds: sounds ?? this.sounds,
        autoQueen: autoQueen ?? this.autoQueen,
        analysisDepth: analysisDepth ?? this.analysisDepth,
        showEvalBar: showEvalBar ?? this.showEvalBar,
        pnpAutoFlip: pnpAutoFlip ?? this.pnpAutoFlip,
        pnpHandoffScreen: pnpHandoffScreen ?? this.pnpHandoffScreen,
        glassEffects: glassEffects ?? this.glassEffects,
        captureEffects: captureEffects ?? this.captureEffects,
      );

  Map<String, dynamic> toJson() => {
        'themeMode': themeMode.index,
        'boardTheme': boardTheme,
        'pieceSet': pieceSet,
        'showCoordinates': showCoordinates,
        'showLegalMoves': showLegalMoves,
        'highlightLastMove': highlightLastMove,
        'animationMs': animationMs,
        'haptics': haptics,
        'sounds': sounds,
        'autoQueen': autoQueen,
        'analysisDepth': analysisDepth,
        'showEvalBar': showEvalBar,
        'pnpAutoFlip': pnpAutoFlip,
        'pnpHandoffScreen': pnpHandoffScreen,
        'glassEffects': glassEffects,
        'captureEffects': captureEffects,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) {
    const d = AppSettings();
    T v<T>(String k, T def) => j[k] is T ? j[k] as T : def;
    return AppSettings(
      themeMode: ThemeMode.values[v<int>('themeMode', d.themeMode.index).clamp(0, 2)],
      boardTheme: v('boardTheme', d.boardTheme),
      pieceSet: v('pieceSet', d.pieceSet),
      showCoordinates: v('showCoordinates', d.showCoordinates),
      showLegalMoves: v('showLegalMoves', d.showLegalMoves),
      highlightLastMove: v('highlightLastMove', d.highlightLastMove),
      animationMs: v('animationMs', d.animationMs),
      haptics: v('haptics', d.haptics),
      sounds: v('sounds', d.sounds),
      autoQueen: v('autoQueen', d.autoQueen),
      analysisDepth: v('analysisDepth', d.analysisDepth),
      showEvalBar: v('showEvalBar', d.showEvalBar),
      pnpAutoFlip: v('pnpAutoFlip', d.pnpAutoFlip),
      pnpHandoffScreen: v('pnpHandoffScreen', d.pnpHandoffScreen),
      glassEffects: v('glassEffects', d.glassEffects),
      captureEffects: v<int>('captureEffects', d.captureEffects).clamp(0, 2),
    );
  }
}
