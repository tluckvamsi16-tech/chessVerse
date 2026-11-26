import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_store.dart';
import '../../../core/theme/board_theme.dart';
import '../domain/app_settings.dart';

class SettingsController extends Notifier<AppSettings> {
  static const _key = 'app';

  @override
  AppSettings build() {
    final json = ref.read(localStoreProvider).readJson(LocalStore.settingsBox, _key);
    return json == null ? const AppSettings() : AppSettings.fromJson(json);
  }

  void update(AppSettings Function(AppSettings s) change) {
    state = change(state);
    ref.read(localStoreProvider).writeJson(LocalStore.settingsBox, _key, state.toJson());
  }

  void reset() => update((_) => const AppSettings());
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

final boardThemeProvider = Provider<BoardTheme>(
    (ref) => BoardTheme.byId(ref.watch(settingsProvider.select((s) => s.boardTheme))));

final pieceSetProvider = Provider<PieceSet>(
    (ref) => PieceSet.byId(ref.watch(settingsProvider.select((s) => s.pieceSet))));
