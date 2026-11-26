import 'package:flutter/material.dart';

/// ChessVerse brand palette.
abstract final class AppColors {
  static const primary = Color(0xFF7C5CFF);
  static const primaryDeep = Color(0xFF5B3FE0);
  static const cyan = Color(0xFF22D3EE);
  static const pink = Color(0xFFF472B6);
  static const amber = Color(0xFFFBBF24);
  static const success = Color(0xFF34D399);
  static const danger = Color(0xFFF87171);
  static const orange = Color(0xFFFB923C);
  static const blue = Color(0xFF60A5FA);

  static const bgDark = Color(0xFF0A0E1A);
  static const bgDark2 = Color(0xFF111735);
  static const bgLight = Color(0xFFF4F5FB);
  static const bgLight2 = Color(0xFFE6E8F7);

  static const brandGradient = LinearGradient(
    colors: [primary, cyan],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const warmGradient = LinearGradient(
    colors: [Color(0xFFFF8A5B), pink],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const greenGradient = LinearGradient(
    colors: [Color(0xFF10B981), Color(0xFF34D399)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const goldGradient = LinearGradient(
    colors: [Color(0xFFF59E0B), Color(0xFFFDE68A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient gradientFor(int i) => const [
        brandGradient,
        warmGradient,
        greenGradient,
        goldGradient,
        LinearGradient(colors: [Color(0xFF3B82F6), Color(0xFF22D3EE)]),
        LinearGradient(colors: [Color(0xFFA855F7), Color(0xFFF472B6)]),
      ][i % 6];
}
