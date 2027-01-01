import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:finbalance/core/providers/daily_pnl.dart';
import 'package:finbalance/data/stocks/stock_service.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

class _Fake implements HttpClientAdapter {
  _Fake(this.routes);
  final Map<String, Object> routes;
  final calls = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
      RequestOptions o, Stream<List<int>>? body, Future<void>? cancel) async {
    calls.add(o);
    return ResponseBody.fromString(jsonEncode(routes[o.path] ?? []), 200,
        headers: {
          Headers.contentTypeHeader: ['application/json']
        });
  }

  @override
  void close({bool force = false}) {}
}

StockPriceClient _client(_Fake f) => StockPriceClient(
    api: Dio(BaseOptions(baseUrl: 'https://x'))..httpClientAdapter = f);

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<FinancialItem> buy(int shares, double price,
      {String type = 'investment_purchase'}) async {
    var holding = await (db.select(db.financialItems)
          ..where((t) => t.subType.equals('stock')))
        .getSingleOrNull();
    final id = holding?.id ??
        await db.into(db.financialItems).insert(const FinancialItemsCompanion(
            profileId: drift.Value(1),
            name: drift.Value('Tata Consultancy'),
            itemType: drift.Value('asset'),
            subType: drift.Value('stock'),
            categoryId: drift.Value(1),
            externalCode: drift.Value('TCS')));
    await db.transactionsDao.recordInvestmentTransaction(
      profileId: 1,
      financialItemId: id,
      categoryId: 1,
      transactionType: type,
      transactionDate: DateTime(2026, 1, 5),
      amountPaise: shares * (price * 100).round(),
      unitsMicroUnits: shares * 1000000,
      unitPriceMicroPaise: priceMicroFromPaise((price * 100).round()),
    );
    return (await db.financialItemsDao.getItemById(id))!;
  }

  test(
      'a buy and a sell move quantity and cost; value falls back to the trade price',
      () async {
    var item = await buy(10, 100);
    expect(item.unitCountMicroUnits, 10 * 1000000);
    expect(item.initialValuePaise, 100000);
    expect(item.currentValuationPaise, 100000);

    item = await buy(4, 120, type: 'redemption');
    expect(item.unitCountMicroUnits, 6 * 1000000);
    expect(item.initialValuePaise, 60000); // average cost kept
    // valued at the last trade price until a close is known
    expect(item.currentValuationPaise, 6 * 12000);
  });

  test(
      'refresh values holdings at the latest close and daily change uses the last two',
      () async {
    final item = await buy(10, 100);
    final fake = _Fake({
      '/symbols/exchange': [
        {'symbol': 'TCS', 'exchange': 'NSE'}
      ],
      '/prices/since': [
        {'symbol': 'TCS', 'date': '2026-01-08', 'close': 10000},
        {'symbol': 'TCS', 'date': '2026-01-09', 'close': 10500},
      ],
    });
    final n = await StockSyncService(db, _client(fake)).refresh(force: true);
    expect(
        await db.appSettingsDao.getSetting(stockExchangesKey), '{"TCS":"NSE"}');
    expect(n, 1);
    final since = fake.calls.singleWhere((c) => c.path == '/prices/since');
    expect(since.queryParameters['symbols'], 'TCS');

    final updated = (await db.financialItemsDao.getItemById(item.id))!;
    expect(updated.currentValuationPaise, 10 * 10500);
    // 10 shares x (105.00 - 100.00) = 50.00
    expect(await dailyPnlPaise(db, [updated]), 5000);

    // a sale after the refresh is valued at the stored close, not the trade price
    final after = await buy(5, 90, type: 'redemption');
    expect(after.currentValuationPaise, 5 * 10500);

    // running again the same day changes nothing (no duplicate rows)
    await StockSyncService(db, _client(fake)).refresh(force: true);
    expect((await db.select(db.valuationHistory).get()).length, 2);
  });

  test('refresh does nothing without holdings or inside 30 minutes', () async {
    final fake = _Fake({});
    final svc = StockSyncService(db, _client(fake));
    expect(await svc.refresh(force: true), 0);
    expect(fake.calls, isEmpty);
    await buy(1, 100);
    fake.routes['/prices/since'] = [
      {'symbol': 'TCS', 'date': '2026-01-09', 'close': 10500},
    ];
    expect(await svc.refresh(), 1);
    expect(await svc.refresh(), 0); // throttled
    // one run: the exchange lookup and the prices
    expect(fake.calls.length, 2);
  });

  test('search and close-on-date read the service', () async {
    final fake = _Fake({
      '/symbols': [
        {'symbol': 'TCS', 'name': 'Tata Consultancy', 'isin': 'X'}
      ],
      '/prices/history': [
        {'date': '2026-01-08', 'close': 10000},
        {'date': '2026-01-09', 'close': 10500},
      ],
    });
    final c = _client(fake);
    final hits = await c.search('tcs');
    expect(hits.single.symbol, 'TCS');
    final close = await c.closeOnOrBefore('TCS', DateTime(2026, 1, 10));
    expect(close!.closePaise, 10500);
    expect(close.date, DateTime(2026, 1, 9));
  });

  test('a cash dividend adds income without changing shares, and can be edited',
      () async {
    final item = await buy(10, 100);
    final id = await db.transactionsDao.recordInvestmentTransaction(
      profileId: 1,
      financialItemId: item.id,
      categoryId: 1,
      transactionType: 'dividend_payout',
      transactionDate: DateTime(2026, 2, 1),
      amountPaise: 5000,
      chargesPaise: 500, // tax deducted
      unitsMicroUnits: 10 * 1000000,
    );
    var after = (await db.financialItemsDao.getItemById(item.id))!;
    expect(after.unitCountMicroUnits, 10 * 1000000);
    expect(after.initialValuePaise, 100000);
    var tx = (await db.transactionsDao.getTransactionById(id))!;
    expect(tx.netAmountPaise, 4500);

    await db.transactionsDao.updateInvestmentTransaction(
      transactionId: id,
      date: DateTime(2026, 2, 2),
      amountPaise: 6000,
      unitsMicroUnits: 10 * 1000000,
      chargesPaise: 600,
    );
    tx = (await db.transactionsDao.getTransactionById(id))!;
    expect((tx.amountPaise, tx.chargesPaise, tx.netAmountPaise),
        (6000, 600, 5400));

    await db.transactionsDao.deleteInvestmentTransaction(id);
    after = (await db.financialItemsDao.getItemById(item.id))!;
    expect(after.unitCountMicroUnits, 10 * 1000000);
  });
}
