import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chess/chess_types.dart';
import '../../../core/chess/game.dart';
import '../../../core/chess/position.dart';
import '../../../core/engine/engine.dart';
import '../../../core/engine/engine_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/board/chess_board.dart';
import '../../../core/widgets/board/game_widgets.dart';
import '../../../core/widgets/glass.dart';
import '../../play/data/game_repository.dart';
import '../../play/domain/game_record.dart';

/// Free analysis board: play any moves, import FEN/PGN, see engine lines.
class AnalysisBoardScreen extends ConsumerStatefulWidget {
  const AnalysisBoardScreen({super.key, this.initialFen, this.initialMoves});

  final String? initialFen;
  final List<String>? initialMoves;

  @override
  ConsumerState<AnalysisBoardScreen> createState() => _AnalysisBoardScreenState();
}

class _AnalysisBoardScreenState extends ConsumerState<AnalysisBoardScreen> {
  late ChessGame _game = ChessGame.fromMoves(widget.initialMoves ?? const [], startFen: widget.initialFen);
  int _ply = 0;
  Side _orientation = Side.white;
  bool _engineOn = true;
  EngineResult? _result;
  String? _analysedFen;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _ply = _game.ply;
    WidgetsBinding.instance.addPostFrameCallback((_) => _analyse());
  }

  Position get _pos => _game.positions[_ply];

  Future<void> _analyse() async {
    if (!_engineOn) return;
    final fen = _pos.fen;
    if (_pos.legalMoves.isEmpty) {
      setState(() => _result = null);
      return;
    }
    setState(() => _busy = true);
    final r = await ref.read(engineServiceProvider).analyse(fen, depth: 16, multiPv: 3, movetimeMs: 1500);
    if (!mounted || _pos.fen != fen) return;
    setState(() {
      _result = r;
      _analysedFen = fen;
      _busy = false;
    });
  }

  void _goto(int ply) {
    setState(() {
      _ply = ply.clamp(0, _game.ply);
      _result = null;
    });
    _analyse();
  }

  void _onMove(Move m) {
    // Playing a move from an earlier position truncates the line (a new variation).
    if (_ply < _game.ply) {
      final moves = _game.uciMoves.take(_ply).toList();
      _game = ChessGame.fromMoves(moves, startFen: _game.startPosition.fen);
    }
    _game.play(m);
    _goto(_game.ply);
  }

  Future<void> _import() async {
    final ctrl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import FEN or PGN'),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          minLines: 3,
          decoration: InputDecoration(
            hintText: 'Paste a FEN string or PGN moves',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final data = await Clipboard.getData('text/plain');
              ctrl.text = data?.text ?? '';
            },
            child: const Text('Paste'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('Load')),
        ],
      ),
    );
    if (text == null || text.trim().isEmpty) return;
    final fenPos = Position.tryParse(text.trim());
    ChessGame? g;
    if (fenPos != null) {
      g = ChessGame(start: fenPos);
    } else {
      g = PgnParser.parse(text);
      if (g != null && g.ply == 0 && !text.contains('FEN')) g = null;
    }
    if (!mounted) return;
    if (g == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not read that FEN or PGN.')));
      return;
    }
    setState(() {
      _game = g!;
      _orientation = g.startPosition.turn;
    });
    _goto(g.ply);
  }

  Future<void> _saveForReview() async {
    if (_game.ply < 2) return;
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    await ref.read(gameRepositoryProvider).save(GameRecord(
          id: id,
          mode: GameMode.friend,
          white: 'White',
          black: 'Black',
          result: '*',
          status: GameStatus.ongoing,
          date: DateTime.now(),
          moves: _game.uciMoves,
          startFen: _game.startPosition.fen,
          timeControl: 'Analysis board',
        ));
    ref.invalidate(gamesProvider);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved to Match History for a full review.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final r = _result != null && _analysedFen == _pos.fen ? _result : null;
    final arrows = <BoardArrow>[];
    if (r != null) {
      for (var i = 0; i < r.lines.length && i < 3; i++) {
        final mv = r.lines[i].move;
        if (mv == null) continue;
        arrows.add(BoardArrow.uci(mv, color: [AppColors.success, AppColors.cyan, AppColors.amber][i].withValues(alpha: i == 0 ? 0.85 : 0.5)));
      }
    }
    return AppScaffold(
      title: 'Analysis Board',
      actions: [
        IconButton(tooltip: 'Import', onPressed: _import, icon: const Icon(Icons.file_download_outlined)),
        PopupMenuButton<String>(
          onSelected: (v) {
            switch (v) {
              case 'flip':
                setState(() => _orientation = _orientation.opposite);
              case 'fen':
                Clipboard.setData(ClipboardData(text: _pos.fen));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('FEN copied')));
              case 'pgn':
                Clipboard.setData(ClipboardData(text: _game.toPgn()));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PGN copied')));
              case 'reset':
                setState(() => _game = ChessGame());
                _goto(0);
              case 'save':
                _saveForReview();
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'flip', child: Text('Flip board')),
            PopupMenuItem(value: 'fen', child: Text('Copy FEN')),
            PopupMenuItem(value: 'pgn', child: Text('Copy PGN')),
            PopupMenuItem(value: 'save', child: Text('Save for full review')),
            PopupMenuItem(value: 'reset', child: Text('Reset board')),
          ],
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 40),
        children: [
          LayoutBuilder(
            builder: (context, box) => Row(
              children: [
                SizedBox(
                  height: box.maxWidth - 20,
                  child: EvalBar(score: r?.score, flipped: _orientation == Side.black),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: ChessBoardView(
                    position: _pos,
                    orientation: _orientation,
                    lastMove: _ply == 0 ? null : _game.moves[_ply - 1].move,
                    arrows: arrows,
                    onMove: _onMove,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(onPressed: _ply == 0 ? null : () => _goto(0), icon: const Icon(Icons.first_page_rounded)),
              const SizedBox(width: 6),
              IconButton.filledTonal(onPressed: _ply == 0 ? null : () => _goto(_ply - 1), icon: const Icon(Icons.chevron_left_rounded)),
              const SizedBox(width: 6),
              IconButton.filledTonal(onPressed: _ply >= _game.ply ? null : () => _goto(_ply + 1), icon: const Icon(Icons.chevron_right_rounded)),
              const SizedBox(width: 6),
              IconButton.filledTonal(onPressed: _ply >= _game.ply ? null : () => _goto(_game.ply), icon: const Icon(Icons.last_page_rounded)),
            ],
          ),
          const SizedBox(height: 8),
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: MoveStrip(sans: _game.sanMoves, selected: _ply == 0 ? null : _ply - 1, onTap: (i) => _goto(i + 1)),
          ),
          const SizedBox(height: 10),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.memory_rounded, color: AppColors.cyan),
                    const SizedBox(width: 8),
                    Expanded(child: Text(ref.read(engineServiceProvider).engineName, style: t.titleSmall)),
                    if (_busy) const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    Switch(
                      value: _engineOn,
                      onChanged: (v) {
                        setState(() => _engineOn = v);
                        if (v) _analyse();
                      },
                    ),
                  ],
                ),
                if (_engineOn && r != null)
                  for (final l in r.lines)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 58,
                            child: Pill(label: l.score.label, color: l.multipv == 1 ? AppColors.success : AppColors.cyan),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(pvToSan(_pos, l.pv, max: 8).join(' '),
                                style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    ),
                if (_pos.isCheckmate) Text('Checkmate.', style: t.bodyMedium),
                if (_pos.isStalemate) Text('Stalemate.', style: t.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
