import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/analysis/game_analysis.dart';
import '../../../core/storage/local_store.dart';
import '../domain/game_record.dart';

/// Persists finished games and their cached analyses.
class GameRepository {
  GameRepository(this._store);

  final LocalStore _store;

  List<GameRecord> all() {
    final list = _store.readAll(LocalStore.gamesBox).map(GameRecord.fromJson).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  GameRecord? byId(String id) {
    final j = _store.readJson(LocalStore.gamesBox, id);
    return j == null ? null : GameRecord.fromJson(j);
  }

  Future<void> save(GameRecord r) => _store.writeJson(LocalStore.gamesBox, r.id, r.toJson());

  Future<void> delete(String id) async {
    await _store.delete(LocalStore.gamesBox, id);
    await _store.delete(LocalStore.analysisBox, id);
  }

  /// Deletes every saved game and cached analysis (profile stats are kept).
  Future<int> deleteAll() async {
    final n = _store.box(LocalStore.gamesBox).length;
    await _store.box(LocalStore.gamesBox).clear();
    await _store.box(LocalStore.analysisBox).clear();
    return n;
  }

  GameAnalysis? analysisFor(String id) {
    final j = _store.readJson(LocalStore.analysisBox, id);
    if (j == null) return null;
    try {
      return GameAnalysis.fromJson(j);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveAnalysis(String id, GameAnalysis a) =>
      _store.writeJson(LocalStore.analysisBox, id, a.toJson());
}

final gameRepositoryProvider = Provider<GameRepository>((ref) => GameRepository(ref.watch(localStoreProvider)));

/// Reactive list of saved games. Call `ref.invalidate(gamesProvider)` after
/// saving or deleting.
final gamesProvider = Provider<List<GameRecord>>((ref) => ref.watch(gameRepositoryProvider).all());
