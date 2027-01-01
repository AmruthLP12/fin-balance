import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';

import '../../database/app_database.dart';
import '../../database/precision/financial_precision.dart';

/// Our own price service (the fin-balance-prices Worker), set at build time:
///   flutter build apk --dart-define=PRICES_API_URL=https://... --dart-define=PRICES_API_KEY=...
/// Empty means "not set": stocks can still be recorded, but not searched or priced.
const _pricesUrl = String.fromEnvironment('PRICES_API_URL');
const _pricesKey = String.fromEnvironment('PRICES_API_KEY');

/// A search result: an NSE or BSE stock or ETF.
class StockHit {
  const StockHit(this.symbol, this.name);
  final String symbol;
  final String name;
}

/// One day's close for a symbol, in paise (raw, not split-adjusted).
class StockClose {
  const StockClose(this.symbol, this.date, this.closePaise);
  final String symbol;
  final DateTime date;
  final int closePaise;
}

/// Price per share in the app's price unit: paise x 10,000 (rupees x 1,000,000).
int priceMicroFromPaise(int paise) => paise * 10000;
int paiseFromPriceMicro(int micro) => (micro / 10000).round();

DateTime _isoDate(String s) {
  final p = s.split('-'); // YYYY-MM-DD
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Reads NSE and BSE end-of-day prices from the price service.
class StockPriceClient {
  StockPriceClient({Dio? api})
      : _api = api ??
            (_pricesUrl.isEmpty
                ? null
                : Dio(BaseOptions(
                    baseUrl: _pricesUrl,
                    connectTimeout: const Duration(seconds: 12),
                    receiveTimeout: const Duration(seconds: 30),
                    headers: {'x-api-key': _pricesKey},
                  )));
  final Dio? _api;

  bool get configured => _api != null;

  /// Stocks and ETFs matching [query] (2+ characters) by symbol or name.
  Future<List<StockHit>> search(String query) async {
    final r = await _api!
        .get<List<dynamic>>('/symbols', queryParameters: {'q': query.trim()});
    return [
      for (final m in r.data ?? const [])
        StockHit(m['symbol'] as String, (m['name'] as String?) ?? ''),
    ];
  }

  /// Symbol -> 'NSE' or 'BSE' (BSE means not listed on NSE).
  Future<Map<String, String>> exchanges(List<String> symbols) async {
    final out = <String, String>{};
    for (var i = 0; i < symbols.length; i += 100) {
      final chunk = symbols.skip(i).take(100).join(',');
      final r = await _api!.get<List<dynamic>>('/symbols/exchange',
          queryParameters: {'symbols': chunk});
      for (final m in r.data ?? const []) {
        out[m['symbol'] as String] = m['exchange'] as String;
      }
    }
    return out;
  }

  /// Closes after [after], oldest first, for up to 100 symbols per request.
  Future<List<StockClose>> since(List<String> symbols, DateTime after) async {
    final out = <StockClose>[];
    for (var i = 0; i < symbols.length; i += 100) {
      final chunk = symbols.skip(i).take(100).join(',');
      final r = await _api!.get<List<dynamic>>('/prices/since',
          queryParameters: {'symbols': chunk, 'date': _iso(after)});
      for (final m in r.data ?? const []) {
        out.add(StockClose(m['symbol'] as String, _isoDate(m['date'] as String),
            (m['close'] as num).round()));
      }
    }
    return out;
  }

  /// Every close from [from] on, oldest first (the service caps one answer at
  /// 3,000 days, about 12 years).
  Future<List<StockClose>> history(String symbol, DateTime from) async {
    final r = await _api!.get<List<dynamic>>('/prices/history',
        queryParameters: {'symbol': symbol, 'from': _iso(from)});
    return [
      for (final m in r.data ?? const [])
        StockClose(
            symbol, _isoDate(m['date'] as String), (m['close'] as num).round()),
    ];
  }

  /// The close on [date], or the last trading day before it (holiday, weekend).
  /// Null when the service has nothing in the 10 days up to [date].
  Future<StockClose?> closeOnOrBefore(String symbol, DateTime date) async {
    final r =
        await _api!.get<List<dynamic>>('/prices/history', queryParameters: {
      'symbol': symbol,
      'from': _iso(date.subtract(const Duration(days: 10))),
      'to': _iso(date),
    });
    final rows = r.data ?? const [];
    if (rows.isEmpty) return null;
    final m = rows.last; // oldest first
    return StockClose(
        symbol, _isoDate(m['date'] as String), (m['close'] as num).round());
  }
}

/// App setting holding a JSON map of held symbol -> exchange.
const stockExchangesKey = 'stock_exchanges';

/// Keeps stock holdings valued at the latest close and remembers the last few
/// closes (in the holding's valuation history) for the daily change.
class StockSyncService {
  StockSyncService(this._db, [StockPriceClient? client])
      : _client = client ?? StockPriceClient();
  final AppDatabase _db;
  final StockPriceClient _client;

  DateTime? _last;

  /// Fetches the last 10 days of closes for every held stock (all profiles)
  /// and revalues the holdings. Returns the number of holdings updated; 0
  /// when there is nothing to do, nothing new, or no price service.
  /// Unless [force], it does nothing within 30 minutes of the last run.
  Future<int> refresh({bool force = false}) async {
    if (!_client.configured) return 0;
    final now = DateTime.now();
    if (!force && _last != null && now.difference(_last!).inMinutes < 30) {
      return 0;
    }
    final items = await (_db.select(_db.financialItems)
          ..where((t) =>
              t.subType.equals('stock') &
              t.status.equals('active') &
              t.externalCode.isNotNull()))
        .get();
    if (items.isEmpty) return 0;

    final symbols = {for (final i in items) i.externalCode!}.toList();
    final closes = await _client.since(
        symbols, DateTime(now.year, now.month, now.day - 10));
    _last = now;
    try {
      final found = await _client.exchanges(symbols);
      if (found.isNotEmpty) {
        await _db.appSettingsDao
            .setSetting(stockExchangesKey, jsonEncode(found));
      }
    } on DioException {
      // Only the NSE / BSE labels depend on this; prices still update.
    }

    final bySymbol = <String, List<StockClose>>{};
    for (final c in closes) {
      bySymbol.putIfAbsent(c.symbol, () => []).add(c);
    }
    var updated = 0;
    await _db.transaction(() async {
      for (final item in items) {
        final days = bySymbol[item.externalCode] ?? const <StockClose>[];
        if (days.isEmpty) continue;
        for (final c in days) {
          final price = priceMicroFromPaise(c.closePaise);
          await _db.into(_db.valuationHistory).insert(
                ValuationHistoryCompanion(
                  financialItemId: Value(item.id),
                  valuationDate: Value(c.date),
                  valuationPaise: Value(
                      FinancialPrecision.calculateValuationPaise(
                          unitCountMicroUnits: item.unitCountMicroUnits,
                          navMicroPaise: price)),
                  unitPriceMicroPaise: Value(price),
                  sourceProvider: const Value('prices'),
                ),
                onConflict: DoUpdate(
                  (_) => ValuationHistoryCompanion(
                    unitPriceMicroPaise: Value(price),
                    valuationPaise: Value(
                        FinancialPrecision.calculateValuationPaise(
                            unitCountMicroUnits: item.unitCountMicroUnits,
                            navMicroPaise: price)),
                  ),
                  target: [
                    _db.valuationHistory.financialItemId,
                    _db.valuationHistory.valuationDate,
                  ],
                ),
              );
        }
        final latest = priceMicroFromPaise(days.last.closePaise);
        await (_db.update(_db.financialItems)
              ..where((t) => t.id.equals(item.id)))
            .write(FinancialItemsCompanion(
          currentValuationPaise: Value(
              FinancialPrecision.calculateValuationPaise(
                  unitCountMicroUnits: item.unitCountMicroUnits,
                  navMicroPaise: latest)),
          updatedAt: Value(DateTime.now().toUtc()),
        ));
        updated++;
      }
    });
    return updated;
  }
}
