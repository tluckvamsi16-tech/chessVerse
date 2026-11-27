import 'package:flutter/material.dart';

/// Colours of a chessboard theme.
class BoardTheme {
  const BoardTheme({
    required this.id,
    required this.name,
    required this.light,
    required this.dark,
    this.lastMove = const Color(0x66F6E05E),
    this.selected = const Color(0x8848BB78),
    this.moveDot = const Color(0x55000000),
    this.check = const Color(0xFFE5332A),
    this.arrow = const Color(0xCC22C55E),
  });

  final String id;
  final String name;
  final Color light;
  final Color dark;
  final Color lastMove;
  final Color selected;
  final Color moveDot;
  final Color check;
  final Color arrow;

  static const all = <BoardTheme>[
    BoardTheme(id: 'slate', name: 'Ivory Slate', light: Color(0xFFE6E1D6), dark: Color(0xFF7A8494), lastMove: Color(0x80D9B26F), selected: Color(0x99D9B26F), moveDot: Color(0x40151515), arrow: Color(0xD9D9B26F)),
    BoardTheme(id: 'onyx', name: 'Onyx', light: Color(0xFF4A4D57), dark: Color(0xFF2B2D35), lastMove: Color(0x70D9B26F), selected: Color(0x99D9B26F), moveDot: Color(0x55FFFFFF), arrow: Color(0xD9D9B26F)),
    BoardTheme(id: 'emerald', name: 'Tournament', light: Color(0xFFEEEED2), dark: Color(0xFF769656)),
    BoardTheme(id: 'wood', name: 'Walnut', light: Color(0xFFF0D9B5), dark: Color(0xFFB58863)),
    BoardTheme(id: 'ocean', name: 'Ocean', light: Color(0xFFDEE3E6), dark: Color(0xFF8CA2AD), lastMove: Color(0x6658A6FF)),
    BoardTheme(id: 'midnight', name: 'Amethyst', light: Color(0xFFB9B4E0), dark: Color(0xFF6E64AE), lastMove: Color(0x66F472B6), arrow: Color(0xCCF472B6)),
    BoardTheme(id: 'coral', name: 'Coral', light: Color(0xFFF6E3D4), dark: Color(0xFFD9826D), lastMove: Color(0x66FDE68A)),
    BoardTheme(id: 'ice', name: 'Glacier', light: Color(0xFFEAF3FA), dark: Color(0xFF9DBBD6), lastMove: Color(0x6622D3EE)),
    BoardTheme(id: 'marble', name: 'Marble', light: Color(0xFFEDEDED), dark: Color(0xFF9A9A9A)),
  ];

  static BoardTheme byId(String id) =>
      all.firstWhere((t) => t.id == id, orElse: () => all.first);
}

/// A bundled piece set (PNG assets under assets/pieces/{id}/).
class PieceSet {
  const PieceSet(this.id, this.name, this.credit);

  final String id;
  final String name;
  final String credit;

  String asset(String code) => 'assets/pieces/$id/$code.png';

  static const all = <PieceSet>[
    PieceSet('cburnett', 'Classic', 'Colin M.L. Burnett — GPLv2+'),
    PieceSet('chessnut', 'Chessnut', 'Alexis Luengas — Apache 2.0'),
    PieceSet('merida', 'Merida', 'Armando H. Marroquin — GPLv2+'),
    PieceSet('fantasy', 'Fantasy', 'Maurizio Monge — MIT'),
    PieceSet('spatial', 'Spatial', 'Maurizio Monge — MIT'),
  ];

  static PieceSet byId(String id) =>
      all.firstWhere((p) => p.id == id, orElse: () => all.first);
}
