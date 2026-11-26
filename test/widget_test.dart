import 'dart:io';

import 'package:chessverse/core/chess/position.dart';
import 'package:chessverse/core/storage/local_store.dart';
import 'package:chessverse/core/widgets/board/chess_board.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('chessboard renders 32 pieces and accepts a tap-move', (tester) async {
    final dir = Directory.systemTemp.createTempSync('chessverse_test');
    final store = await tester.runAsync(() => LocalStore.openAt(dir.path));
    String? played;
    await tester.pumpWidget(ProviderScope(
      overrides: [localStoreProvider.overrideWithValue(store!)],
      child: MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: ChessBoardView(position: Position.initial, onMove: (m) => played = m.uci),
          ),
        ),
      ),
    ));
    expect(find.byType(Image), findsNWidgets(32));

    // Tap e2 then e4 (squares are 50px on a 400px board, White at the bottom).
    final origin = tester.getTopLeft(find.byType(ChessBoardView));
    await tester.tapAt(origin + const Offset(4 * 50 + 25, 6 * 50 + 25));
    await tester.pump();
    await tester.tapAt(origin + const Offset(4 * 50 + 25, 4 * 50 + 25));
    await tester.pump();
    expect(played, 'e2e4');
  });
}
