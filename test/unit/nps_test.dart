import 'package:drift/native.dart';
import 'package:finbalance/data/nps/nps_service.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeClient extends NpsNavClient {
  int navE = 50000000; // ₹50
  @override
  Future<List<({String code, String name, int? navMicro})>> schemes() async => [
        (code: 'E', name: 'Equity', navMicro: navE),
        (code: 'G', name: 'Gilt', navMicro: 20000000),
      ];
}

void main() {
  late AppDatabase db;
  late _FakeClient client;
  late NpsService svc;
  late int profile;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    client = _FakeClient();
    svc = NpsService(db, client: client);
    profile = (await db.profilesDao.getAllProfiles()).first.id;
  });
  tearDown(() => db.close());

  test('split adds up and rejects bad percentages', () async {
    expect(splitByPercent(1001, {'E': 5000, 'G': 5000}), {'E': 501, 'G': 500});
    expect(
        () => svc.createAccount(
            profileId: profile, name: 'x', percents: {'E': 6000, 'G': 3000}),
        throwsArgumentError);
  });

  test('contributions, NAV refresh, split change affects only the future',
      () async {
    final id = await svc.createAccount(
        profileId: profile, name: 'NPS', percents: {'E': 6000, 'G': 4000});
    await svc.addContribution(
        itemId: id,
        amountPaise: 1000000, // ₹10,000
        date: DateTime(2025, 5, 1),
        navs: {'E': 40000000, 'G': 20000000});
    var item = (await db.financialItemsDao.getItemById(id))!;
    expect(item.initialValuePaise, 1000000);
    expect(item.currentValuationPaise, 1000000); // valued at buy NAV

    await svc.refreshNavs(); // E 40 -> 50, G stays 20
    item = (await db.financialItemsDao.getItemById(id))!;
    // E: 6000 at 40 -> 150 units x 50 = 7500; G: 4000 unchanged
    expect(item.currentValuationPaise, 1150000);

    await svc.saveAllocation(id, {'E': 10000});
    await svc.addContribution(
        itemId: id,
        amountPaise: 500000,
        date: DateTime(2025, 6, 1),
        navs: {'E': 50000000});
    final lots = await db.select(db.npsLots).get();
    expect(lots.length, 3); // old 2 untouched + 1 new
    item = (await db.financialItemsDao.getItemById(id))!;
    expect(item.initialValuePaise, 1500000);
    expect(item.currentValuationPaise, 1650000);

    final txn = lots.last.transactionId;
    await svc.deleteContribution(id, txn);
    item = (await db.financialItemsDao.getItemById(id))!;
    expect(item.initialValuePaise, 1000000);
    expect((await db.select(db.npsLots).get()).length, 2);
  });

  test('decimal percentages split and a contribution can be edited', () async {
    final id = await svc.createAccount(
        profileId: profile,
        name: 'NPS',
        percents: {'E': 3350, 'G': 6650}); // 33.5% / 66.5%
    expect(percentLabel(3350), '33.5');
    expect(percentLabel(6000), '60');
    final txn = await svc.addContribution(
        itemId: id,
        amountPaise: 1000000,
        date: DateTime(2025, 5, 1),
        navs: {'E': 40000000, 'G': 20000000});
    var lots = await db.select(db.npsLots).get();
    expect(lots.map((l) => l.amountPaise).toList(), [335000, 665000]);

    await svc.updateContribution(
        itemId: id,
        transactionId: txn,
        amountPaise: 2000000,
        date: DateTime(2025, 6, 2),
        navs: {'E': 50000000, 'G': 25000000});
    lots = await db.select(db.npsLots).get();
    expect(lots.map((l) => l.amountPaise).toList(), [670000, 1330000]);
    expect(lots.first.unitsMicro, unitsMicroFor(670000, 50000000));
    final item = (await db.financialItemsDao.getItemById(id))!;
    expect(item.initialValuePaise, 2000000);
    final t = (await db.transactionsDao.getTransactionById(txn))!;
    expect(t.amountPaise, 2000000);
    expect(t.transactionDate, DateTime(2025, 6, 2));
  });
}
