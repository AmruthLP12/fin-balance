import 'package:drift/native.dart';
import 'package:finbalance/data/assets/recurring_deposit_service.dart';
import 'package:finbalance/data/assets/savings_plan.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late int profile;
  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    profile = (await db.profilesDao.getAllProfiles()).first.id;
  });
  tearDown(() => db.close());

  Future<int> open(SavingsPlan plan, {DateTime? validTill}) =>
      db.transactionsDao.openSavingsAccount(
        profileId: profile,
        subType: 'insurance',
        name: 'LIC',
        openedOn: plan.first,
        maturityDate: validTill,
        policyNo: ' 123456 ',
        plan: plan,
      );

  Future<List<Transaction>> entries(int id) =>
      db.transactionsDao.getTransactionsByItem(profile, id);

  test('yearly premium: past years are added up to today, then wait', () async {
    final id = await open(SavingsPlan(
        amountPaise: 1200000,
        first: DateTime(2024, 3, 15),
        frequency: 'yearly'));
    final posted =
        await applyDueDepositTransactions(db, today: DateTime(2026, 12, 15));
    expect(posted, 3); // Mar 2024, Mar 2025, Mar 2026
    final item = (await db.financialItemsDao.getItemById(id))!;
    expect(item.externalCode, '123456');
    expect(item.initialValuePaise, 3600000);
    expect(item.currentValuationPaise, 3600000);
    expect((await entries(id)).map((t) => t.transactionDate).toSet(),
        {DateTime(2024, 3, 15), DateTime(2025, 3, 15), DateTime(2026, 3, 15)});
    // nothing more until next March
    expect(
        await applyDueDepositTransactions(db, today: DateTime(2027, 3, 14)), 0);
    expect(
        await applyDueDepositTransactions(db, today: DateTime(2027, 3, 15)), 1);
  });

  test('quarterly and half-yearly steps, month-end clamped', () async {
    final q = await open(SavingsPlan(
        amountPaise: 100000,
        first: DateTime(2026, 1, 31),
        frequency: 'quarterly'));
    final h = await open(SavingsPlan(
        amountPaise: 100000,
        first: DateTime(2026, 1, 31),
        frequency: 'half_yearly'));
    await applyDueDepositTransactions(db, today: DateTime(2026, 12, 15));
    final dates = (await entries(q)).map((t) => t.transactionDate).toList()
      ..sort();
    expect(dates, [
      DateTime(2026, 1, 31),
      DateTime(2026, 4, 30), // clamped, then back to the 31st
      DateTime(2026, 7, 31),
      DateTime(2026, 10, 31),
    ]);
    expect((await entries(h)).length, 2); // Jan 31, Jul 31
  });

  test('premiums stop at the valid-until date (inclusive)', () async {
    final id = await open(
        SavingsPlan(
            amountPaise: 50000,
            first: DateTime(2026, 1, 10),
            until: DateTime(2026, 3, 10),
            frequency: 'monthly'),
        validTill: DateTime(2026, 3, 10));
    await applyDueDepositTransactions(db, today: DateTime(2026, 12, 15));
    expect((await entries(id)).length, 3); // Jan, Feb, Mar 10
  });

  test('bonus and interest add to the value, not to premiums paid', () async {
    final id = await open(SavingsPlan(
        amountPaise: 100000, first: DateTime(2026, 6, 1), frequency: 'yearly'));
    await applyDueDepositTransactions(db, today: DateTime(2026, 12, 15));
    final dao = db.transactionsDao;
    final bonus = await dao.recordSavingsEntry(
        itemId: id,
        type: 'bonus_received',
        amountPaise: 25000,
        date: DateTime(2026, 12, 1));
    await dao.recordSavingsEntry(
        itemId: id,
        type: 'interest_received',
        amountPaise: 5000,
        date: DateTime(2026, 12, 2));
    var item = (await db.financialItemsDao.getItemById(id))!;
    expect(item.initialValuePaise, 100000); // premiums only
    expect(item.currentValuationPaise, 130000);

    // every entry can be edited ...
    await dao.updateSavingsEntry(
        transactionId: bonus, amountPaise: 30000, date: DateTime(2026, 12, 1));
    item = (await db.financialItemsDao.getItemById(id))!;
    expect(item.currentValuationPaise, 135000);

    // ... and deleted, premiums included
    final premium = (await entries(id))
        .firstWhere((t) => t.transactionType == 'investment_purchase');
    await dao.deleteSavingsEntry(premium.id);
    await dao.deleteSavingsEntry(bonus);
    item = (await db.financialItemsDao.getItemById(id))!;
    expect(item.initialValuePaise, 0);
    expect(item.currentValuationPaise, 5000); // just the interest left
  });
}
