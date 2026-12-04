import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'database_provider.dart';

const _hideAmountsKey = 'hide_amounts';

/// Whether money amounts are masked (••••) on the family overview. Off by
/// default; the choice is remembered.
class HideAmountsNotifier extends StateNotifier<bool> {
  final Ref _ref;

  HideAmountsNotifier(this._ref) : super(false) {
    _load();
  }

  Future<void> _load() async {
    try {
      final saved = await _ref
          .read(databaseProvider)
          .appSettingsDao
          .getSetting(_hideAmountsKey);
      if (saved != null) state = saved == 'true';
    } catch (_) {
      // Keep the default if the database is unavailable (isolated widget tests).
    }
  }

  Future<void> toggle() async {
    state = !state;
    try {
      await _ref
          .read(databaseProvider)
          .appSettingsDao
          .setSetting(_hideAmountsKey, '$state');
    } catch (_) {}
  }
}

final hideAmountsProvider = StateNotifierProvider<HideAmountsNotifier, bool>(
    (ref) => HideAmountsNotifier(ref));
