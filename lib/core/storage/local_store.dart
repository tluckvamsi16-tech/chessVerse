import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

/// Thin wrapper around Hive boxes. All values are stored as JSON strings,
/// which keeps the schema flexible without code generation.
class LocalStore {
  LocalStore._(this._boxes);

  static const settingsBox = 'settings';
  static const profileBox = 'profile';
  static const gamesBox = 'games';
  static const progressBox = 'progress';
  static const puzzlesBox = 'puzzles';
  static const analysisBox = 'analysis';

  static const _all = [settingsBox, profileBox, gamesBox, progressBox, puzzlesBox, analysisBox];

  final Map<String, Box<String>> _boxes;

  static Future<LocalStore> open() async {
    await Hive.initFlutter('chessverse');
    final boxes = <String, Box<String>>{};
    for (final name in _all) {
      boxes[name] = await Hive.openBox<String>(name);
    }
    return LocalStore._(boxes);
  }

  /// Opens the store in a plain directory (used by tests; no Flutter plugins).
  static Future<LocalStore> openAt(String directory) async {
    Hive.init(directory);
    final boxes = <String, Box<String>>{};
    for (final name in _all) {
      boxes[name] = await Hive.openBox<String>(name);
    }
    return LocalStore._(boxes);
  }

  Box<String> box(String name) => _boxes[name]!;

  Map<String, dynamic>? readJson(String boxName, String key) {
    final raw = _boxes[boxName]!.get(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> writeJson(String boxName, String key, Map<String, dynamic> value) =>
      _boxes[boxName]!.put(key, jsonEncode(value));

  Future<void> delete(String boxName, String key) => _boxes[boxName]!.delete(key);

  List<Map<String, dynamic>> readAll(String boxName) {
    final res = <Map<String, dynamic>>[];
    for (final raw in _boxes[boxName]!.values) {
      try {
        res.add(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {}
    }
    return res;
  }

  Future<void> clearAll() async {
    for (final b in _boxes.values) {
      await b.clear();
    }
  }
}

/// Overridden in main() with the opened store.
final localStoreProvider = Provider<LocalStore>((ref) {
  throw UnimplementedError('localStoreProvider must be overridden');
});
