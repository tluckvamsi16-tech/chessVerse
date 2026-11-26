import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chess/chess_types.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/nav.dart';
import '../../../core/widgets/board/chess_board.dart';
import '../../../core/widgets/glass.dart';
import '../../profile/application/profile_controller.dart';
import '../data/content_repository.dart';
import '../domain/content_models.dart';
import 'opening_detail_screen.dart';

String openingRef(Opening o) => '${o.isGambit ? 'gambit' : 'opening'}:${o.id}';

class OpeningListScreen extends ConsumerStatefulWidget {
  const OpeningListScreen({super.key, required this.gambits});

  final bool gambits;

  @override
  ConsumerState<OpeningListScreen> createState() => _OpeningListScreenState();
}

class _OpeningListScreenState extends ConsumerState<OpeningListScreen> {
  String _query = '';
  String _side = 'all';

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(contentProvider);
    final profile = ref.watch(profileProvider);
    final t = Theme.of(context).textTheme;
    var list = widget.gambits ? content.gambitAcademy : content.openingAcademy;
    if (_side != 'all') list = list.where((o) => o.side == _side).toList();
    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      list = list.where((o) => o.name.toLowerCase().contains(q) || o.eco.toLowerCase().contains(q)).toList();
    }
    return AppScaffold(
      title: widget.gambits ? 'Gambit Academy' : 'Opening Academy',
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search by name or ECO',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.06),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final s in ['all', 'white', 'black'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(switch (s) { 'white' => 'For White', 'black' => 'For Black', _ => 'All' }),
                      selected: _side == s,
                      onSelected: (_) => setState(() => _side = s),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final o = list[i];
                final done = profile.completed.contains(openingRef(o));
                return EntranceFade(
                  index: i,
                  child: GlassCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    onTap: () => pushPage(context, OpeningDetailScreen(opening: o)),
                    child: Row(
                      children: [
                        Hero(
                          tag: 'board-${o.id}',
                          child: MiniBoard(fen: o.finalFen, size: 78, orientation: o.forWhite ? Side.white : Side.black),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(o.name, style: t.titleMedium),
                              Text(o.tagline, style: t.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  Pill(label: o.eco, color: AppColors.cyan),
                                  Pill(label: o.forWhite ? 'White' : 'Black', color: o.forWhite ? Colors.white : AppColors.primary),
                                  Pill(label: ['', 'Beginner', 'Intermediate', 'Advanced'][o.level.clamp(1, 3)], color: AppColors.amber),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Icon(done ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
                            color: done ? AppColors.success : null),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
