import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'database_provider.dart';

const _autoHideNavBarKey = 'auto_hide_navbar';

/// Whether the bottom navigation bar slides away while scrolling down (on by
/// default). Persisted in app settings.
class AutoHideNavBarNotifier extends StateNotifier<bool> {
  final Ref _ref;

  AutoHideNavBarNotifier(this._ref) : super(true) {
    _load();
  }

  Future<void> _load() async {
    try {
      final saved = await _ref
          .read(databaseProvider)
          .appSettingsDao
          .getSetting(_autoHideNavBarKey);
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
          .setSetting(_autoHideNavBarKey, '$value');
    } catch (_) {}
  }
}

final autoHideNavBarProvider =
    StateNotifierProvider<AutoHideNavBarNotifier, bool>(
        (ref) => AutoHideNavBarNotifier(ref));
