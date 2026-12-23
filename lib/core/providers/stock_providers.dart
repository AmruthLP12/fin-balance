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
