import 'package:flutter/material.dart';

/// ChessVerse premium palette: deep graphite surfaces, a single champagne-gold
/// accent and quiet, desaturated semantic colours.
abstract final class AppColors {
  // Accent
  static const primary = Color(0xFFD9B26F); // champagne gold
  static const primaryDeep = Color(0xFFB8914E);
  static const onPrimary = Color(0xFF1B1408);

  // Semantic (muted, never neon)
  static const cyan = Color(0xFF8FB3D9); // info / steel blue
  static const blue = Color(0xFF8FB3D9);
  static const pink = Color(0xFFC9909F); // rose
  static const amber = Color(0xFFE3B15C);
  static const orange = Color(0xFFD9925B);
  static const success = Color(0xFF6CC08B);
  static const danger = Color(0xFFE5675F);

  // Surfaces
  static const bgDark = Color(0xFF0C0D10);
  static const bgDark2 = Color(0xFF111217);
  static const surfaceDark = Color(0xFF16171C);
  static const surfaceDark2 = Color(0xFF1D1F25);
  static const bgLight = Color(0xFFF6F4EF);
  static const bgLight2 = Color(0xFFEFEBE3);
  static const surfaceLight = Color(0xFFFFFFFF);

  static const textMutedDark = Color(0xFF9A9CA6);
  static const textMutedLight = Color(0xFF6E6A62);

  static const brandGradient = LinearGradient(
    colors: [Color(0xFFE8C98D), Color(0xFFC79A52)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const warmGradient = LinearGradient(
    colors: [Color(0xFFE0A47A), Color(0xFFC77F58)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const greenGradient = LinearGradient(
    colors: [Color(0xFF7FCB9B), Color(0xFF4FA474)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const goldGradient = brandGradient;

  /// Accent tints used for icon tiles. Deliberately restrained.
  static LinearGradient gradientFor(int i) => const [
        brandGradient,
        LinearGradient(colors: [Color(0xFF9DBBDD), Color(0xFF7396BE)]),
        greenGradient,
        LinearGradient(colors: [Color(0xFFD3A2AE), Color(0xFFB27A89)]),
        warmGradient,
        LinearGradient(colors: [Color(0xFFB3AEDB), Color(0xFF8C86BF)]),
      ][i.abs() % 6];
}
