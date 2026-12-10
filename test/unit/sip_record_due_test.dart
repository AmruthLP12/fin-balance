import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a schedule starting in the past records its start date at once',
      () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final p = await db.profilesDao.createProfile(
        const FinancialProfilesCompanion(
            name: drift.Value('V'),
            relationship: drift.Value('Self'),
            isDefault: drift.Value(true)));
    final cat =
        (await db.categoriesDao.getCategoriesByClassification('asset')).first;
    await db.mutualFundDao.upsertScheme(const MutualFundSchemesCompanion(
        schemeCode: drift.Value(1), schemeName: drift.Value('F')));
    final h = await db.financialItemsDao.insertItem(FinancialItemsCompanion(
        profileId: drift.Value(p),
        name: const drift.Value('F'),
        itemType: const drift.Value('asset'),
        subType: const drift.Value('mutual_fund'),
        categoryId: drift.Value(cat.id),
        externalCode: const drift.Value('1')));
    final now = DateTime.now();
    final start = DateTime.utc(now.year, now.month, now.day)
        .subtract(const Duration(days: 8));
    await db.mutualFundDao.upsertNavRecords(1, [
      NavHistoryCompanion(
          schemeCode: const drift.Value(1),
          navDate: drift.Value(start),
          navMicroPaise: const drift.Value(100000000)),
    ]);
    final sip = await db.sipsDao.createSipWithPeriod(
        profileId: p,
        schemeCode: 1,
        name: 'x',
        startDate: start,
        amountPaise: 100000,
        deductionDay: start.day,
        installmentCount: 3,
        financialItemId: h);
    expect(await db.sipsDao.recordDueInstallments(sip), 1);
    final inst = await db.sipsDao.watchInstallments(sip).first;
    expect(inst.where((i) => i.status == 'recorded').length, 1);
    expect(inst.where((i) => i.status == 'upcoming').length, 2);
    final item = (await db.financialItemsDao.getItemById(h))!;
    expect(item.initialValuePaise, 100000);
    expect(item.unitCountMicroUnits, greaterThan(0));
  });

  test(
      'due installments are recorded for every plan, not twice, and not on top of a purchase already there',
      () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final p = await db.profilesDao.createProfile(
        const FinancialProfilesCompanion(
            name: drift.Value('V'),
            relationship: drift.Value('Self'),
            isDefault: drift.Value(true)));
    final cat =
        (await db.categoriesDao.getCategoriesByClassification('asset')).first;
    await db.mutualFundDao.upsertScheme(const MutualFundSchemesCompanion(
        schemeCode: drift.Value(1), schemeName: drift.Value('F')));
    final h = await db.financialItemsDao.insertItem(FinancialItemsCompanion(
        profileId: drift.Value(p),
        name: const drift.Value('F'),
        itemType: const drift.Value('asset'),
        subType: const drift.Value('mutual_fund'),
        categoryId: drift.Value(cat.id),
        externalCode: const drift.Value('1')));
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final d1 = today.subtract(const Duration(days: 20));
    final d2 = today.subtract(const Duration(days: 10));
    await db.mutualFundDao.upsertNavRecords(1, [
      for (final d in [d1, d2])
        NavHistoryCompanion(
            schemeCode: const drift.Value(1),
            navDate: drift.Value(d),
            navMicroPaise: const drift.Value(100000000)),
    ]);
    // d1 was already bought (e.g. CAS import: 699.97 + 0.03 charges).
    await db.transactionsDao.recordInvestmentTransaction(
        profileId: p,
        financialItemId: h,
        categoryId: cat.id,
        transactionType: 'investment_purchase',
        transactionDate: d1,
        amountPaise: 69997,
        chargesPaise: 3,
        unitsMicroUnits: 70000);
    final sip = await db.sipsDao.createSipWithPeriod(
        profileId: p,
        schemeCode: 1,
        name: 'x',
        startDate: d1,
        amountPaise: 70000,
        deductionDay: d1.day,
        frequency: 'weekly',
        installmentCount: 3,
        financialItemId: h);
    var prepared = 0;
    final n = await db.sipsDao.recordAllDueInstallments(prepare: (_) async {
      prepared++;
    });
    expect(prepared, 1);
    expect(n,
        2); // weekly: the first date links to the purchase already there, two are bought
    final txs = await db.transactionsDao.getTransactionsByItem(p, h);
    expect(txs.length, 3);
    // A second run adds nothing.
    expect(await db.sipsDao.recordAllDueInstallments(), 0);
    expect(
        (await db.sipsDao.watchInstallments(sip).first)
            .where((i) => i.status == 'recorded')
            .length,
        3);
  });

  test('adding a period closes every open one and restarts a stopped plan',
      () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final p = await db.profilesDao.createProfile(
        const FinancialProfilesCompanion(
            name: drift.Value('V'),
            relationship: drift.Value('Self'),
            isDefault: drift.Value(true)));
    await db.mutualFundDao.upsertScheme(const MutualFundSchemesCompanion(
        schemeCode: drift.Value(1), schemeName: drift.Value('F')));
    final sip = await db.sipsDao.createSipWithPeriod(
        profileId: p,
        schemeCode: 1,
        name: 'x',
        startDate: DateTime.utc(2026, 12, 3),
        amountPaise: 70000,
        deductionDay: 3,
        installmentCount: 2);
    await db.sipsDao.addSchedulePeriod(
        sipPlanId: sip,
        effectiveFrom: DateTime.utc(2026, 12, 5),
        amountPaise: 70000,
        deductionDay: 5);
    await db.sipsDao.closeSchedulePeriod(sipPlanId: sip);
    expect((await db.sipsDao.getSipById(sip))!.status, 'stopped');
    await db.sipsDao.addSchedulePeriod(
        sipPlanId: sip,
        effectiveFrom: DateTime.utc(2026, 12, 10),
        amountPaise: 70000,
        deductionDay: 10);
    final open = (await db.sipsDao.watchSchedulePeriods(sip).first)
        .where((x) => x.status == 'active');
    expect(open.length, 1);
    expect((await db.sipsDao.getSipById(sip))!.status, 'active');
  });
}
