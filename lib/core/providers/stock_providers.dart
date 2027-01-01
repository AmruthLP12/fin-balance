import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/stocks/stock_service.dart';
import 'database_provider.dart';

final stockPriceClientProvider = Provider((ref) => StockPriceClient());

final stockSyncServiceProvider = Provider((ref) => StockSyncService(
    ref.watch(databaseProvider), ref.watch(stockPriceClientProvider)));

/// Stocks and ETFs matching a search text.
final stockSearchProvider = FutureProvider.autoDispose
    .family<List<StockHit>, String>(
        (ref, q) => ref.watch(stockPriceClientProvider).search(q));

/// The last 5 years of closes for one symbol, oldest first (for the price chart
/// and trailing returns). Empty without a price service.
final stockHistoryProvider = FutureProvider.autoDispose
    .family<List<StockClose>, String>((ref, symbol) async {
  final client = ref.watch(stockPriceClientProvider);
  if (!client.configured) return const [];
  final now = DateTime.now();
  return client.history(symbol, DateTime(now.year - 5, now.month, now.day));
});

/// Held symbol -> 'NSE' or 'BSE', as last told by the price service.
final stockExchangeProvider = StreamProvider<Map<String, String>>((ref) => ref
    .watch(databaseProvider)
    .appSettingsDao
    .watchSetting(stockExchangesKey)
    .map((v) => v == null
        ? const <String, String>{}
        : Map<String, String>.from(jsonDecode(v) as Map)));

/// Item id -> the latest closing price per share (paise) and its day.
final latestStockPriceProvider =
    StreamProvider<Map<int, ({int paise, DateTime date})>>((ref) {
  final db = ref.watch(databaseProvider);
  final query = db.select(db.valuationHistory)
    ..where((t) =>
        t.sourceProvider.equals('prices') & t.unitPriceMicroPaise.isNotNull())
    ..orderBy([(t) => OrderingTerm.asc(t.valuationDate)]);
  return query.watch().map((rows) => {
        for (final r in rows) // oldest first, so the latest wins
          r.financialItemId: (
            paise: paiseFromPriceMicro(r.unitPriceMicroPaise!),
            date: r.valuationDate
          )
      });
});
