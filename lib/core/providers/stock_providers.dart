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
