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
}
