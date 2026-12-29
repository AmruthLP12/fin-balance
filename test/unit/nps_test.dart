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
  bool offline = false;
  int lastTwoCalls = 0;
  @override
  Future<({int latest, int prev, DateTime date})?> lastTwo(String code) async {
    lastTwoCalls++;
    if (offline) throw StateError('offline');
    return (
      latest: code == 'E' ? navE : 20000000,
      prev: 48000000,
      date: DateTime(2026, 12, 9)
    );
  }

  @override
  Future<int?> navOn(String code, DateTime date) async {
    if (offline) throw StateError('offline');
    return code == 'E' ? 40000000 : 20000000;
  }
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

  test('daily change is units x (latest NAV - previous NAV), kept for the day',
      () async {
    final id = await svc
        .createAccount(profileId: profile, name: 'NPS', percents: {'E': 10000});
    await svc.addContribution(
        itemId: id,
        amountPaise: 1000000, // 250 units at NAV 40
        date: DateTime(2025, 5, 1),
        navs: {'E': 40000000});
    final d = (await svc.dailyChange(id))!;
    expect(d.changePaise, 50000); // 250 x (50 - 48) = Rs 500
    expect(d.basePaise, 1200000); // 250 x 48
    expect(d.date, DateTime(2026, 12, 9));
    client.offline = true; // today's figure was kept, so no new request
    expect((await svc.dailyChange(id))!.changePaise, 50000);
    expect(client.lastTwoCalls, 1);
  });

  test('NAV as of is the newest NAV date, not the refresh day', () async {
    final id = await svc
        .createAccount(profileId: profile, name: 'NPS', percents: {'E': 10000});
    await svc.addContribution(
        itemId: id,
        amountPaise: 1000000,
        date: DateTime(2025, 5, 1),
        navs: {'E': 40000000});
    await svc.refreshNavs();
    final e =
        (await db.select(db.npsSchemes).get()).firstWhere((s) => s.code == 'E');
    expect(e.navDate, DateTime(2026, 12, 9));
    final g =
        (await db.select(db.npsSchemes).get()).firstWhere((s) => s.code == 'G');
    expect(g.navDate, isNull); // not held: no date claimed
  });

  test('an account can be renamed', () async {
    final id = await svc
        .createAccount(profileId: profile, name: 'NPS', percents: {'E': 10000});
    await svc.renameAccount(id, '  APY ');
    expect((await db.financialItemsDao.getItemById(id))!.name, 'APY');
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

  test('monthly auto-add fills past months once and waits when offline',
      () async {
    final id = await svc.createAccount(
        profileId: profile, name: 'APY', percents: {'E': 5000, 'G': 5000});
    final now = DateTime.now();
    // Started 2 months ago on the 31st: months are clamped to their length.
    final start = DateTime(now.year, now.month - 2, 28);
    await svc.setMonthly(id, amountPaise: 100000, start: start);
    client.offline = true;
    expect(await svc.postDueMonthly(), 0);
    expect((await svc.monthly(id))!.posted, 0);

    client.offline = false;
    final due = [0, 1, 2]
        .where((k) => !NpsService.monthlyDate(start, k)
            .isAfter(DateTime(now.year, now.month, now.day)))
        .length;
    expect(await svc.postDueMonthly(), due);
    expect(await svc.postDueMonthly(), 0); // nothing posted twice
    final item = (await db.financialItemsDao.getItemById(id))!;
    expect(item.initialValuePaise, 100000 * due);
    expect((await db.select(db.npsLots).get()).length, due * 2);

    await svc.clearMonthly(id);
    expect(await svc.monthly(id), isNull);
  });

  test('monthly dates keep the day, shortened for short months', () {
    final s = DateTime(2026, 1, 31);
    expect(NpsService.monthlyDate(s, 0), DateTime(2026, 1, 31));
    expect(NpsService.monthlyDate(s, 1), DateTime(2026, 2, 28));
    expect(NpsService.monthlyDate(s, 2), DateTime(2026, 3, 31));
  });
}
