import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'database_provider.dart';

const _hideStatusBarKey = 'hide_status_bar';

/// Whether the phone's status bar (clock, battery, signal) is hidden while the
/// app is open (on by default). Swiping down from the top shows it briefly.
class HideStatusBarNotifier extends StateNotifier<bool> {
  final Ref _ref;

  HideStatusBarNotifier(this._ref) : super(true) {
    _load();
  }

  Future<void> _load() async {
    try {
      final saved = await _ref
          .read(databaseProvider)
          .appSettingsDao
          .getSetting(_hideStatusBarKey);
      if (saved != null) state = saved == 'true';
    } catch (_) {
      // Keep the default if the database is unavailable (isolated widget tests).
    }
  }

  Future<void> set(bool value) async {
    state = value;
    try {
      await _ref
          .read(databaseProvider)
          .appSettingsDao
          .setSetting(_hideStatusBarKey, '$value');
    } catch (_) {}
  }
}

final hideStatusBarProvider =
    StateNotifierProvider<HideStatusBarNotifier, bool>(
        (ref) => HideStatusBarNotifier(ref));

/// Applies the setting to the system UI (bottom gesture bar stays).
void applyStatusBarMode(bool hide) {
  SystemChrome.setEnabledSystemUIMode(
    hide ? SystemUiMode.manual : SystemUiMode.edgeToEdge,
    overlays: hide ? [SystemUiOverlay.bottom] : SystemUiOverlay.values,
  );
}
