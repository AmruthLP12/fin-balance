import 'package:flutter/material.dart' show DateUtils;
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';

import '../../database/app_database.dart';
import 'nps_statement.dart';

/// NAVs are rupees x 1,000,000; units are stored x 10,000 (4 decimals), so
/// units = paise x 1e8 / nav and paise = units x nav / 1e8.
const _scale = 100000000;

int unitsMicroFor(int amountPaise, int navMicro) =>
    amountPaise * _scale ~/ navMicro;
int valuePaiseFor(int unitsMicro, int navMicro) =>
    unitsMicro * navMicro ~/ _scale;

/// Percentages are stored in hundredths (33.5% = 3350), so 10000 = 100%.
const fullPercent = 10000;

String percentLabel(int hundredths) =>
    (hundredths / 100).toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

/// Splits [amountPaise] by percentages in hundredths; the rounding rest goes to
/// the first scheme so the parts always add up to the amount.
Map<String, int> splitByPercent(int amountPaise, Map<String, int> percents) {
  final out = {
    for (final e in percents.entries)
      e.key: amountPaise * e.value ~/ fullPercent
  };
  final rest = amountPaise - out.values.fold<int>(0, (a, b) => a + b);
  if (out.isNotEmpty) out[out.keys.first] = out[out.keys.first]! + rest;
  return out;
}

int _micro(num nav) => (nav * 1000000).round();

/// Our own NAV service (the fin-balance-prices Worker), set at build time:
///   flutter build apk --dart-define=PRICES_API_URL=https://... --dart-define=PRICES_API_KEY=...
/// Empty means "not set", and only npsnav.in is used.
const _pricesUrl = String.fromEnvironment('PRICES_API_URL');
const _pricesKey = String.fromEnvironment('PRICES_API_KEY');

DateTime _isoDate(String s) {
  final p = s.split('-'); // YYYY-MM-DD
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

/// NPS NAVs. Our own price service (official NPS CRA file, merged with
/// npsnav.in on the server) is asked first; npsnav.in directly is only the
/// fallback, for when that is not set up, offline, or has nothing.
/// (npsnav.in data is CC BY-NC 4.0, which is why we are moving off it.)
class NpsNavClient {
  NpsNavClient({Dio? dio, Dio? api})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: 'https://npsnav.in/api',
              connectTimeout: const Duration(seconds: 12),
              receiveTimeout: const Duration(seconds: 30),
              // npsnav.in refuses clients without a browser-like User-Agent.
              headers: {
                'Accept': 'application/json',
                'User-Agent': 'Mozilla/5.0 (Linux; Android 14; FinBalance)',
              },
            )),
        _api = api ??
            (_pricesUrl.isEmpty
                ? null
                : Dio(BaseOptions(
                    baseUrl: _pricesUrl,
                    connectTimeout: const Duration(seconds: 12),
                    receiveTimeout: const Duration(seconds: 30),
                    headers: {'x-api-key': _pricesKey},
                  )));
  final Dio _dio;
  final Dio? _api;

  /// Who answered the last lookup: 'service' (our price service), 'npsnav'
  /// (the service failed or had nothing), 'npsnav-newer' (npsnav.in had a newer
  /// NAV than the service) or 'npsnav-unset' (this build has no
  /// service configured). Shown on the NPS page so you can tell.
  String lastSource = '';
  final _history = <String, List<dynamic>>{}; // so a date change is instant

  /// Runs [f] against our service; null when it is not set up or fails, so the
  /// caller falls back to npsnav.in.
  Future<T?> _ours<T>(Future<T?> Function(Dio api) f) async {
    final api = _api;
    if (api == null) return null;
    try {
      return await f(api);
    } catch (_) {
      return null;
    }
  }

  Future<List<dynamic>> _data(String path) async {
    final r = await _dio.get<dynamic>(path);
    return (r.data as Map)['data'] as List;
  }

  Future<List<dynamic>> _list(Dio api, String path,
      [Map<String, dynamic>? q]) async {
    final r = await api.get<dynamic>(path, queryParameters: q);
    return r.data as List;
  }

  /// Forget the downloaded histories so the next lookup is fresh.
  void clearHistory() => _history.clear();

  /// Every scheme with its latest NAV.
  Future<List<({String code, String name, int? navMicro})>> schemes() async {
    final mine = await _ours((api) async {
      final names = await _list(api, '/nps/schemes');
      final codes = [for (final e in names) e['code'] as String];
      final navs = <String, num>{};
      for (var i = 0; i < codes.length; i += 100) {
        final chunk =
            codes.sublist(i, i + 100 > codes.length ? codes.length : i + 100);
        for (final e
            in await _list(api, '/nps/latest', {'codes': chunk.join(',')})) {
          navs[e['code'] as String] = e['nav'] as num;
        }
      }
      if (names.isEmpty || navs.isEmpty) return null;
      return [
        for (final e in names)
          (
            code: e['code'] as String,
            name: e['name'] as String,
            navMicro: navs[e['code']] == null ? null : _micro(navs[e['code']]!),
          )
      ];
    });
    if (mine != null) {
      lastSource = 'service';
      return mine;
    }
    lastSource = _api == null ? 'npsnav-unset' : 'npsnav';

    final names = await _data('/schemes');
    final navs = {
      for (final e in await _data('/latest-min'))
        (e as List)[0] as String: e[1] as num
    };
    return [
      for (final e in names)
        (
          code: (e as List)[0] as String,
          name: e[1] as String,
          navMicro: navs[e[0]] == null ? null : _micro(navs[e[0]]!),
        )
    ];
  }

  /// The newest NAV, the one before it and the newest date, or null.
  Future<({int latest, int prev, DateTime date})?> lastTwo(String code) async {
    final mine = await _ours((api) async {
      final rows = await _list(api, '/nps/latest', {'codes': code});
      if (rows.isEmpty || rows[0]['prevNav'] == null) return null;
      return (
        latest: _micro(rows[0]['nav'] as num),
        prev: _micro(rows[0]['prevNav'] as num),
        date: _isoDate(rows[0]['date'] as String),
      );
    });
    // Ask npsnav.in too and keep whichever is newer: either one can lag.
    final List<dynamic> rows;
    try {
      rows = _history[code] ??= await _data('/historical/$code');
    } catch (_) {
      if (mine != null) return mine;
      rethrow;
    }
    if (rows.length < 2) return mine;
    final p =
        (rows[0]['date'] as String).split('-'); // DD-MM-YYYY, newest first
    final theirs = (
      latest: _micro(rows[0]['nav'] as num),
      prev: _micro(rows[1]['nav'] as num),
      date: DateTime(int.parse(p[2]), int.parse(p[1]), int.parse(p[0])),
    );
    if (mine != null && !theirs.date.isAfter(mine.date)) return mine;
    if (mine != null) lastSource = 'npsnav-newer';
    return theirs;
  }

  /// The NAV in force on [date] (the latest one on or before it), or null.
  Future<int?> navOn(String code, DateTime date) async {
    final mine = await _ours<({int? nav, DateTime? date})>((api) async {
      final to = '${date.year.toString().padLeft(4, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}';
      final rows = await _list(api, '/nps/history', {'code': code, 'to': to});
      if (rows.isNotEmpty) {
        // A NAV much older than the date is a gap in our data, not the NAV in
        // force: only npsnav.in can answer then.
        final on = _isoDate(rows[0]['date'] as String);
        return date.difference(on).inDays > 10
            ? null
            : (nav: _micro(rows[0]['nav'] as num), date: on);
      }
      // Nothing on or before the date. If our database holds this scheme's whole
      // history and it starts later, the scheme did not exist yet: that is the
      // answer, no need to ask npsnav.in (which may not be reachable).
      final first = (await api
              .get<dynamic>('/nps/first', queryParameters: {'code': code}))
          .data as Map;
      final start = first['date'] as String?;
      return first['backfilled'] == true &&
              start != null &&
              _isoDate(start).isAfter(date)
          ? (nav: null, date: null)
          : null;
    });
    if (mine != null) {
      // Nothing can be newer than a NAV of the very day asked for.
      final on = mine.date;
      if (on == null || DateUtils.isSameDay(on, date)) return mine.nav;
    }

    try {
      final rows = _history[code] ??= await _data('/historical/$code');
      for (final e in rows) {
        final p = (e['date'] as String).split('-'); // DD-MM-YYYY, newest first
        final d = DateTime(int.parse(p[2]), int.parse(p[1]), int.parse(p[0]));
        if (d.isAfter(date)) continue;
        return mine != null && !d.isAfter(mine.date!)
            ? mine.nav
            : _micro(e['nav'] as num);
      }
    } catch (_) {
      if (mine == null) rethrow;
    }
    return mine?.nav;
  }
}

class NpsMonthly {
  const NpsMonthly(this.amountPaise, this.start, this.posted);
  final int amountPaise;
  final DateTime start;
  final int posted; // how many months were already added
}

class NpsService {
  NpsService(this.db, {NpsNavClient? client}) : _client = client;
  final AppDatabase db;
  NpsNavClient? _client;
  NpsNavClient get client => _client ??= NpsNavClient();

  /// Loads the scheme list and latest NAVs, then revalues every NPS account.
  Future<void> refreshNavs() async {
    client.clearHistory();
    final list = await client.schemes();
    await db.batch((b) => b.insertAllOnConflictUpdate(db.npsSchemes, [
          for (final s in list)
            NpsSchemesCompanion.insert(
                code: s.code,
                name: s.name,
                navMicro: Value(s.navMicro),
                // The list has no dates; the real one is stamped below for
                // the schemes you hold (the refresh time is not a NAV date).
                navDate: const Value(null)),
        ]));
    await _stampNavDates();
    await db.appSettingsDao.setSetting('nps_nav_source', client.lastSource);
    final items = await (db.select(db.financialItems)
          ..where((t) => t.subType.equals('nps')))
        .get();
    for (final i in items) {
      await recalc(i.id);
    }
    await db.appSettingsDao.setSetting(
        'nps_last_refresh', DateTime.now().toUtc().toIso8601String());
  }

  /// Sets "NAV as of" to the date of the newest NAV (from the history) for each
  /// scheme held in an NPS account, and keeps the daily-change figures.
  Future<void> _stampNavDates() async {
    final codes =
        (await db.select(db.npsLots).get()).map((l) => l.schemeCode).toSet();
    final now = DateTime.now();
    final today = '${now.year}-${now.month}-${now.day}';
    for (final code in codes) {
      try {
        final d = await client.lastTwo(code);
        if (d == null) continue;
        await (db.update(db.npsSchemes)..where((t) => t.code.equals(code)))
            .write(NpsSchemesCompanion(
                navMicro: Value(d.latest), navDate: Value(d.date)));
        await db.appSettingsDao.setSetting('nps_day_$code',
            '${d.latest}|${d.prev}|${d.date.toIso8601String()}|$today');
      } catch (_) {} // offline for this one: leave it undated
    }
  }

  Future<DateTime?> lastRefresh() async => DateTime.tryParse(
      await db.appSettingsDao.getSetting('nps_last_refresh') ?? '');

  Future<bool> hasAccounts() async => (await (db.select(db.financialItems)
            ..where((t) => t.subType.equals('nps'))
            ..limit(1))
          .get())
      .isNotEmpty;

  Future<int> createAccount({
    required int profileId,
    required String name,
    required Map<String, int> percents,
    String? notes,
  }) async {
    _checkPercents(percents);
    return db.transaction(() async {
      final id = await db.financialItemsDao.insertItem(FinancialItemsCompanion(
        profileId: Value(profileId),
        name: Value(name),
        itemType: const Value('asset'),
        subType: const Value('nps'),
        categoryId: Value(await db.categoriesDao.categoryIdForSubType('nps')),
        startDate: Value(DateTime.now()),
        notes: notes == null || notes.trim().isEmpty
            ? const Value.absent()
            : Value(notes.trim()),
      ));
      await _writeAllocation(id, percents);
      return id;
    });
  }

  Future<void> renameAccount(int itemId, String name) =>
      (db.update(db.financialItems)..where((t) => t.id.equals(itemId)))
          .write(FinancialItemsCompanion(name: Value(name.trim())));

  /// Changes the split for FUTURE contributions only.
  Future<void> saveAllocation(int itemId, Map<String, int> percents) async {
    _checkPercents(percents);
    await db.transaction(() => _writeAllocation(itemId, percents));
  }

  void _checkPercents(Map<String, int> p) {
    if (p.isEmpty || p.values.any((v) => v <= 0)) {
      throw ArgumentError('Pick at least one scheme with a percentage.');
    }
    if (p.values.fold<int>(0, (a, b) => a + b) != fullPercent) {
      throw ArgumentError('Percentages must total exactly 100.');
    }
  }

  Future<void> _writeAllocation(int itemId, Map<String, int> p) async {
    await (db.delete(db.npsAllocations)..where((t) => t.itemId.equals(itemId)))
        .go();
    for (final e in p.entries) {
      await db.into(db.npsAllocations).insert(NpsAllocationsCompanion.insert(
          itemId: itemId, schemeCode: e.key, percent: e.value));
    }
  }

  Future<Map<String, int>> allocation(int itemId) async => {
        for (final a in await (db.select(db.npsAllocations)
              ..where((t) => t.itemId.equals(itemId)))
            .get())
          a.schemeCode: a.percent
      };

  // ---- Same amount every month (APY, or a fixed NPS deduction) ----
  // Kept as one setting per account: "amountPaise|yyyy-mm-dd|postedCount".

  String _mKey(int itemId) => 'nps_monthly_$itemId';

  Future<NpsMonthly?> monthly(int itemId) async {
    final v = await db.appSettingsDao.getSetting(_mKey(itemId));
    final p = v?.split('|');
    final start = p == null || p.length != 3 ? null : DateTime.tryParse(p[1]);
    return start == null
        ? null
        : NpsMonthly(int.parse(p![0]), start, int.parse(p[2]));
  }

  /// Turns the monthly entry on (or changes its amount). Changing the start
  /// date restarts the count, so only do that before anything was posted.
  Future<void> setMonthly(int itemId,
      {required int amountPaise, required DateTime start}) async {
    if (amountPaise <= 0) throw ArgumentError('Amount must be above zero.');
    final old = await monthly(itemId);
    final same = old != null &&
        old.start.year == start.year &&
        old.start.month == start.month &&
        old.start.day == start.day;
    final d = '${start.year}-${start.month.toString().padLeft(2, '0')}-'
        '${start.day.toString().padLeft(2, '0')}';
    await db.appSettingsDao
        .setSetting(_mKey(itemId), '$amountPaise|$d|${same ? old.posted : 0}');
  }

  Future<void> clearMonthly(int itemId) =>
      db.appSettingsDao.setSetting(_mKey(itemId), '');

  /// The k-th date: the start day each month (the last day if it is shorter).
  static DateTime monthlyDate(DateTime start, int k) {
    final last = DateTime(start.year, start.month + k + 1, 0).day;
    return DateTime(
        start.year, start.month + k, start.day > last ? last : start.day);
  }

  bool _posting = false;

  /// Adds every monthly contribution that has come due, with that day's NAV.
  /// Stops quietly when the NAV cannot be fetched (offline) and tries again
  /// the next time. Returns how many were added.
  Future<int> postDueMonthly() async {
    if (_posting) return 0;
    _posting = true;
    var added = 0;
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final items = await (db.select(db.financialItems)
            ..where((t) => t.subType.equals('nps')))
          .get();
      for (final i in items) {
        final cfg = await monthly(i.id);
        final alloc = await allocation(i.id);
        if (cfg == null || alloc.isEmpty) continue;
        var k = cfg.posted;
        while (!monthlyDate(cfg.start, k).isAfter(today)) {
          final date = monthlyDate(cfg.start, k);
          final navs = <String, int>{};
          try {
            for (final c in alloc.keys) {
              final n = await client.navOn(c, date);
              if (n == null) throw StateError('No NAV for $c');
              navs[c] = n;
            }
          } catch (_) {
            break;
          }
          await db.transaction(() async {
            await addContribution(
                itemId: i.id,
                amountPaise: cfg.amountPaise,
                date: date,
                navs: navs,
                notes: 'Monthly (auto)');
            k++;
            await db.appSettingsDao.setSetting(_mKey(i.id),
                '${cfg.amountPaise}|${cfg.start.toIso8601String().substring(0, 10)}|$k');
          });
          added++;
        }
      }
    } finally {
      _posting = false;
    }
    return added;
  }

  /// Records one contribution, split by the account's current percentages.
  /// [navs] gives the NAV (x 1,000,000) for each scheme on [date].
  Future<int> addContribution({
    required int itemId,
    required int amountPaise,
    required DateTime date,
    required Map<String, int> navs,
    String? notes,
  }) async {
    if (amountPaise <= 0) throw ArgumentError('Amount must be above zero.');
    final percents = await allocation(itemId);
    final parts = splitByPercent(amountPaise, percents);
    for (final code in parts.keys) {
      if ((navs[code] ?? 0) <= 0) throw ArgumentError('Missing NAV for $code.');
    }
    return db.transaction(() async {
      final item = await db.financialItemsDao.getItemById(itemId);
      if (item == null) throw ArgumentError('Account does not exist.');
      final txn =
          await db.transactionsDao.insertTransaction(TransactionsCompanion(
        profileId: Value(item.profileId),
        financialItemId: Value(itemId),
        transactionType: const Value('investment_purchase'),
        categoryId: Value(item.categoryId),
        transactionDate: Value(date),
        amountPaise: Value(amountPaise),
        netAmountPaise: Value(amountPaise),
        notes: notes == null || notes.trim().isEmpty
            ? const Value.absent()
            : Value(notes.trim()),
      ));
      for (final e in parts.entries) {
        if (e.value <= 0) continue;
        await db.into(db.npsLots).insert(NpsLotsCompanion.insert(
            itemId: itemId,
            transactionId: txn,
            schemeCode: e.key,
            amountPaise: e.value,
            navMicro: navs[e.key]!,
            unitsMicro: unitsMicroFor(e.value, navs[e.key]!)));
      }
      await recalc(itemId);
      return txn;
    });
  }

  /// Adds contributions read from a statement, keeping the statement's own NAV
  /// and units. A contribution already there (same date, scheme, amount and
  /// units) is skipped, so importing the same statement twice is harmless.
  Future<({int imported, int duplicates})> importEntries(
      int itemId, List<NpsImportEntry> entries) async {
    return db.transaction(() async {
      final item = await db.financialItemsDao.getItemById(itemId);
      if (item == null) throw ArgumentError('Account does not exist.');
      String key(DateTime d, String code, int amount, int units) =>
          '${d.year}-${d.month}-${d.day}|$code|$amount|$units';
      final have = <String>{};
      final lots = await (db.select(db.npsLots)
            ..where((t) => t.itemId.equals(itemId)))
          .get();
      if (lots.isNotEmpty) {
        final dates = {
          for (final t in await (db.select(db.transactions)
                ..where((t) => t.financialItemId.equals(itemId)))
              .get())
            t.id: t.transactionDate
        };
        for (final l in lots) {
          final d = dates[l.transactionId];
          if (d != null) {
            have.add(key(d, l.schemeCode, l.amountPaise, l.unitsMicro));
          }
        }
      }
      var imported = 0, duplicates = 0;
      for (final e in entries) {
        if (e.parts.entries.every((p) => have.contains(
            key(e.date, p.key, p.value.amountPaise, p.value.unitsMicro)))) {
          duplicates++;
          continue;
        }
        final txn =
            await db.transactionsDao.insertTransaction(TransactionsCompanion(
          profileId: Value(item.profileId),
          financialItemId: Value(itemId),
          transactionType: const Value('investment_purchase'),
          categoryId: Value(item.categoryId),
          transactionDate: Value(e.date),
          amountPaise: Value(e.amountPaise),
          netAmountPaise: Value(e.amountPaise),
          notes: Value(e.description),
        ));
        for (final p in e.parts.entries) {
          await db.into(db.npsLots).insert(NpsLotsCompanion.insert(
              itemId: itemId,
              transactionId: txn,
              schemeCode: p.key,
              amountPaise: p.value.amountPaise,
              navMicro: p.value.navMicro,
              unitsMicro: p.value.unitsMicro));
        }
        imported++;
      }
      await recalc(itemId);
      return (imported: imported, duplicates: duplicates);
    });
  }

  /// Edits a contribution's amount, date or NAVs. The money is split in the
  /// same proportions as when it was first added.
  Future<void> updateContribution({
    required int itemId,
    required int transactionId,
    required int amountPaise,
    required DateTime date,
    required Map<String, int> navs,
  }) async {
    if (amountPaise <= 0) throw ArgumentError('Amount must be above zero.');
    await db.transaction(() async {
      final old = await (db.select(db.npsLots)
            ..where((t) => t.transactionId.equals(transactionId))
            ..orderBy([(t) => OrderingTerm.asc(t.id)]))
          .get();
      final total = old.fold<int>(0, (a, l) => a + l.amountPaise);
      if (old.isEmpty || total <= 0) throw ArgumentError('Nothing to edit.');
      final parts = splitByPercent(amountPaise, {
        for (final l in old) l.schemeCode: l.amountPaise * fullPercent ~/ total
      });
      // Rounding can leave the weights a hair under 100%; splitByPercent puts
      // the rest on the first scheme, so the parts still add up.
      for (final l in old) {
        final nav = navs[l.schemeCode] ?? 0;
        if (nav <= 0) throw ArgumentError('Missing NAV for ${l.schemeCode}.');
        final part = parts[l.schemeCode]!;
        await (db.update(db.npsLots)..where((t) => t.id.equals(l.id))).write(
            NpsLotsCompanion(
                amountPaise: Value(part),
                navMicro: Value(nav),
                unitsMicro: Value(unitsMicroFor(part, nav))));
      }
      await (db.update(db.transactions)
            ..where((t) => t.id.equals(transactionId)))
          .write(TransactionsCompanion(
        transactionDate: Value(date),
        amountPaise: Value(amountPaise),
        netAmountPaise: Value(amountPaise),
      ));
      await recalc(itemId);
    });
  }

  Future<void> deleteContribution(int itemId, int transactionId) async {
    await db.transaction(() async {
      await (db.delete(db.npsLots)
            ..where((t) => t.transactionId.equals(transactionId)))
          .go();
      await db.transactionsDao.deleteTransaction(transactionId);
      await recalc(itemId);
    });
  }

  /// Invested = all contributions; value = units x each scheme's latest NAV.
  /// How much an NPS account moved on the latest NAV day: for each scheme,
  /// units x (newest NAV - the NAV before it). Needs the NAV history, which is
  /// fetched once a day per scheme and then kept; null if it can't be had.
  Future<({int changePaise, int basePaise, DateTime date})?> dailyChange(
      int itemId) async {
    final lots = await (db.select(db.npsLots)
          ..where((t) => t.itemId.equals(itemId)))
        .get();
    final units = <String, int>{};
    for (final l in lots) {
      units[l.schemeCode] = (units[l.schemeCode] ?? 0) + l.unitsMicro;
    }
    final now = DateTime.now();
    final today = '${now.year}-${now.month}-${now.day}';
    var change = 0, base = 0;
    DateTime? date;
    for (final e in units.entries) {
      if (e.value <= 0) continue;
      final key = 'nps_day_${e.key}'; // latest|prev|navDate|fetchedOn
      var parts = (await db.appSettingsDao.getSetting(key) ?? '').split('|');
      if (parts.length != 4 || parts[3] != today) {
        try {
          final d = await client.lastTwo(e.key);
          if (d != null) {
            parts = [
              '${d.latest}',
              '${d.prev}',
              d.date.toIso8601String(),
              today
            ];
            await db.appSettingsDao.setSetting(key, parts.join('|'));
          }
        } catch (_) {} // offline: use what was kept, if anything
      }
      if (parts.length != 4) continue;
      final latest = int.parse(parts[0]), prev = int.parse(parts[1]);
      change += valuePaiseFor(e.value, latest) - valuePaiseFor(e.value, prev);
      base += valuePaiseFor(e.value, prev);
      final d = DateTime.parse(parts[2]);
      if (date == null || d.isAfter(date)) date = d;
    }
    return date == null
        ? null
        : (changePaise: change, basePaise: base, date: date);
  }

  Future<void> recalc(int itemId) async {
    final item = await db.financialItemsDao.getItemById(itemId);
    if (item == null) return;
    final lots = await (db.select(db.npsLots)
          ..where((t) => t.itemId.equals(itemId))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    final latest = {
      for (final s in await db.select(db.npsSchemes).get())
        if (s.navMicro != null) s.code: s.navMicro!
    };
    var invested = 0, value = 0;
    for (final l in lots) {
      invested += l.amountPaise;
      // No fresh NAV yet: value at the NAV it was bought at.
      value += valuePaiseFor(l.unitsMicro, latest[l.schemeCode] ?? l.navMicro);
    }
    await db.financialItemsDao.updateItem(item.copyWith(
      initialValuePaise: invested,
      currentValuationPaise: value,
      updatedAt: DateTime.now().toUtc(),
    ));
  }
}
