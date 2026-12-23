import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../database/app_database.dart';
import 'database_provider.dart';

/// Today's change (paise) across mutual fund and stock holdings: units held
/// times the difference between the latest and previous NAV (or close). Null
/// when no holding has two prices on record yet.
Future<int?> dailyPnlPaise(AppDatabase db, List<FinancialItem> assets) async {
  final fundChange = await _fundChange(db, assets);
  final stockChange = await _stockChange(db, assets);
  if (fundChange == null && stockChange == null) return null;
  return (fundChange ?? 0) + (stockChange ?? 0);
}

/// Stocks: the holding's last two closes, kept in its valuation history.
Future<int?> _stockChange(AppDatabase db, List<FinancialItem> assets) async {
  final stocks = {
    for (final a in assets)
      if (a.subType == 'stock' && a.unitCountMicroUnits > 0)
        a.id: a.unitCountMicroUnits
  };
  if (stocks.isEmpty) return null;
  final rows = await db.customSelect(
    'SELECT financial_item_id, unit_price_micro_paise, rn FROM ('
    'SELECT financial_item_id, unit_price_micro_paise, ROW_NUMBER() OVER '
    '(PARTITION BY financial_item_id ORDER BY valuation_date DESC) AS rn '
    'FROM valuation_history WHERE financial_item_id IN (${stocks.keys.join(',')})'
    ') WHERE rn <= 2',
    readsFrom: {db.valuationHistory},
  ).get();
  final latest = <int, int>{}, previous = <int, int>{};
  for (final r in rows) {
    final id = r.read<int>('financial_item_id');
    final price = r.read<int?>('unit_price_micro_paise');
    if (price == null) continue;
    (r.read<int>('rn') == 1 ? latest : previous)[id] = price;
  }
  int? total;
  for (final e in stocks.entries) {
    final l = latest[e.key], p = previous[e.key];
    if (l == null || p == null) continue;
    total = (total ?? 0) + (e.value * (l - p) * 100 / 1e12).round();
  }
  return total;
}

Future<int?> _fundChange(AppDatabase db, List<FinancialItem> assets) async {
  final units = <int, int>{}; // scheme code -> micro units
  for (final a in assets) {
    final code =
        a.subType == 'stock' ? null : int.tryParse(a.externalCode ?? '');
    if (code != null && a.unitCountMicroUnits > 0) {
      units[code] = (units[code] ?? 0) + a.unitCountMicroUnits;
    }
  }
  if (units.isEmpty) return null;
  final rows = await db.customSelect(
    'SELECT scheme_code, nav_micro_paise, rn FROM ('
    'SELECT scheme_code, nav_micro_paise, ROW_NUMBER() OVER '
    '(PARTITION BY scheme_code ORDER BY nav_date DESC) AS rn '
    'FROM nav_history WHERE scheme_code IN (${units.keys.join(',')})'
    ') WHERE rn <= 2',
    readsFrom: {db.navHistory},
  ).get();
  final latest = <int, int>{}, previous = <int, int>{};
  for (final r in rows) {
    final code = r.read<int>('scheme_code');
    final nav = r.read<int>('nav_micro_paise');
    (r.read<int>('rn') == 1 ? latest : previous)[code] = nav;
  }
  int? total;
  for (final e in units.entries) {
    final l = latest[e.key], p = previous[e.key];
    if (l == null || p == null) continue;
    // units/1e6 * (navDiff/1e6 rupees) * 100 paise
    total = (total ?? 0) + (e.value * (l - p) * 100 / 1e12).round();
  }
  return total;
}

final dailyPnlProvider = StreamProvider<int?>((ref) async* {
  final db = ref.watch(databaseProvider);
  final assets = ref.watch(activeProfileAssetsProvider).value ?? [];
  yield await dailyPnlPaise(db, assets);
  yield* db
      .tableUpdates(
          TableUpdateQuery.onAllTables([db.navHistory, db.valuationHistory]))
      .asyncMap((_) => dailyPnlPaise(db, assets));
});

/// Today's change per holding (item id -> paise and percent), for sorting.
/// Holdings without two NAVs on record are left out.
final dailyChangeByItemProvider =
    StreamProvider<Map<int, ({int paise, double pct})>>((ref) async* {
  final db = ref.watch(databaseProvider);
  final assets = ref.watch(activeProfileAssetsProvider).value ?? [];
  Future<Map<int, ({int paise, double pct})>> load() async {
    final out = <int, ({int paise, double pct})>{};
    for (final a in assets) {
      if (a.unitCountMicroUnits <= 0) continue;
      final paise = await dailyPnlPaise(db, [a]);
      if (paise == null) continue;
      final before = a.currentValuationPaise - paise;
      out[a.id] = (paise: paise, pct: before > 0 ? paise * 100 / before : 0);
    }
    return out;
  }

  yield await load();
  yield* db
      .tableUpdates(
          TableUpdateQuery.onAllTables([db.navHistory, db.valuationHistory]))
      .asyncMap((_) => load());
});

/// Today's change per family member (profile id -> paise; null when none of
/// their funds has two NAVs yet) and the family total under key 0.
final householdDailyPnlProvider = StreamProvider<Map<int, int?>>((ref) async* {
  final db = ref.watch(databaseProvider);
  final assets = ref.watch(householdAssetsProvider).value ?? [];
  Future<Map<int, int?>> load() async {
    final byProfile = <int, List<FinancialItem>>{};
    for (final a in assets) {
      byProfile.putIfAbsent(a.profileId, () => []).add(a);
    }
    final out = <int, int?>{};
    int? total;
    for (final e in byProfile.entries) {
      final v = await dailyPnlPaise(db, e.value);
      out[e.key] = v;
      if (v != null) total = (total ?? 0) + v;
    }
    out[0] = total;
    return out;
  }

  yield await load();
  yield* db
      .tableUpdates(
          TableUpdateQuery.onAllTables([db.navHistory, db.valuationHistory]))
      .asyncMap((_) => load());
});
