import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:finbalance/data/assets/recurring_deposit_service.dart';
import 'package:finbalance/data/assets/savings_plan.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late int profileId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    profileId = await db.profilesDao.createProfile(
      const FinancialProfilesCompanion(
        name: drift.Value('Test'),
        relationship: drift.Value('Self'),
        isDefault: drift.Value(true),
      ),
    );
  });

  tearDown(() => db.close());

  Future<FinancialItem> account(int id) async =>
      (await db.financialItemsDao.getItemById(id))!;

  test('balance follows deposits and interest', () async {
    final id = await db.transactionsDao.openSavingsAccount(
      profileId: profileId,
      subType: 'ppf',
      name: 'PPF',
      openedOn: DateTime(2026, 4, 1),
      openingPaise: 100000,
    );
    var a = await account(id);
    expect(a.initialValuePaise, 100000);
    expect(a.currentValuationPaise, 100000);

    await db.transactionsDao.recordSavingsEntry(
        itemId: id,
        type: 'investment_purchase',
        amountPaise: 50000,
        date: DateTime(2026, 5, 1));
    final interest = await db.transactionsDao.recordSavingsEntry(
        itemId: id,
        type: 'interest_received',
        amountPaise: 7000,
        date: DateTime(2027, 3, 31));
    a = await account(id);
    expect(a.initialValuePaise, 150000); // deposited
    expect(a.currentValuationPaise, 157000); // plus interest

    await db.transactionsDao.updateSavingsEntry(
        transactionId: interest,
        amountPaise: 9000,
        date: DateTime(2027, 3, 31));
    expect((await account(id)).currentValuationPaise, 159000);

    await db.transactionsDao.deleteSavingsEntry(interest);
    a = await account(id);
    expect(a.currentValuationPaise, 150000);

    expect(
        () => db.transactionsDao.recordSavingsEntry(
            itemId: id,
            type: 'voluntary_deposit', // folded into plain deposits
            amountPaise: 100,
            date: DateTime(2027, 4, 1)),
        throwsArgumentError);
    expect(
        () => db.transactionsDao.recordSavingsEntry(
            itemId: id,
            type: 'interest_received',
            amountPaise: 0,
            date: DateTime(2027, 4, 1)),
        throwsArgumentError);
  });

  test('monthly deduction posts deposits up to today, and can be stopped',
      () async {
    final id = await db.transactionsDao.openSavingsAccount(
      profileId: profileId,
      subType: 'sss',
      name: 'SSS',
      openedOn: DateTime(2026, 1, 1),
      plan: SavingsPlan(amountPaise: 100000, first: DateTime(2026, 2, 10)),
    );
    final posted =
        await applyDueDepositTransactions(db, today: DateTime(2026, 4, 15));
    expect(posted, 3); // 10 Feb, 10 Mar, 10 Apr
    var a = await account(id);
    expect(a.initialValuePaise, 300000);
    expect(a.currentValuationPaise, 300000);

    // Running again the same day posts nothing more.
    expect(
        await applyDueDepositTransactions(db, today: DateTime(2026, 4, 15)), 0);

    final plan =
        (await db.recurringTransactionsDao.getSchedulesByItem(profileId, id))
            .single;
    await db.transactionsDao.stopSavingsPlan(plan.id);
    expect(
        await applyDueDepositTransactions(db, today: DateTime(2026, 8, 1)), 0);
    a = await account(id);
    expect(a.initialValuePaise, 300000);
  });

  test('a first deduction in the past is caught up to today', () async {
    final id = await db.transactionsDao.openSavingsAccount(
      profileId: profileId,
      subType: 'ppf',
      name: 'Old PPF',
      openedOn: DateTime(2025, 1, 15),
      openingPaise: 50000,
      // same amount and day as the opening deposit, one month on
      plan: SavingsPlan(amountPaise: 50000, first: DateTime(2025, 2, 15)),
    );
    final posted =
        await applyDueDepositTransactions(db, today: DateTime(2025, 5, 20));
    expect(posted, 4); // 15 Feb, Mar, Apr, May
    final a = await account(id);
    expect(a.initialValuePaise, 250000); // opening + 4 deductions
  });

  test('PPF and SSS are filed under their own ledger categories', () async {
    Future<String> categoryOf(int id) async {
      final item = await account(id);
      return (await (db.select(db.financialCategories)
                ..where((c) => c.id.equals(item.categoryId)))
              .getSingle())
          .name;
    }

    final ppf = await db.transactionsDao.openSavingsAccount(
        profileId: profileId,
        subType: 'ppf',
        name: 'PPF',
        openedOn: DateTime(2026, 1, 1),
        openingPaise: 10000);
    final sss = await db.transactionsDao.openSavingsAccount(
        profileId: profileId,
        subType: 'sss',
        name: 'SSS',
        openedOn: DateTime(2026, 1, 1),
        openingPaise: 10000);
    expect(await categoryOf(ppf), 'PPF');
    expect(await categoryOf(sss), 'SSS');
    final txn = await (db.select(db.transactions)
          ..where((t) => t.financialItemId.equals(sss)))
        .getSingle();
    expect(txn.categoryId, (await account(sss)).categoryId);
  });

  test('repair moves misfiled deposits and their ledger entries out of Bonds',
      () async {
    final bonds = await (db.select(db.financialCategories)
          ..where((c) => c.name.equals('Bonds')))
        .getSingle();
    final id = await db.transactionsDao.openSavingsAccount(
        profileId: profileId,
        subType: 'ppf',
        name: 'PPF',
        openedOn: DateTime(2026, 1, 1),
        openingPaise: 10000);
    await db.customStatement(
        'UPDATE financial_items SET category_id = ${bonds.id}');
    await db
        .customStatement('UPDATE transactions SET category_id = ${bonds.id}');
    await db.categoriesDao.repairHoldingCategories();
    final ppfCat = await db.categoriesDao.categoryIdForSubType('ppf');
    expect((await account(id)).categoryId, ppfCat);
    final txn = await (db.select(db.transactions)
          ..where((t) => t.financialItemId.equals(id)))
        .getSingle();
    expect(txn.categoryId, ppfCat);
  });

  test('a plan can end after a number of installments or on a date', () async {
    final id = await db.transactionsDao.openSavingsAccount(
      profileId: profileId,
      subType: 'ppf',
      name: 'PPF',
      openedOn: DateTime(2025, 1, 1),
    );
    await db.transactionsDao.addSavingsPlan(
        id,
        SavingsPlan(
            amountPaise: 10000, first: DateTime(2025, 1, 31), installments: 3));
    await db.transactionsDao.addSavingsPlan(
        id,
        SavingsPlan(
            amountPaise: 20000,
            first: DateTime(2025, 6, 10),
            until: DateTime(2025, 8, 10)));
    await applyDueDepositTransactions(db, today: DateTime(2026, 1, 1));
    // 31 Jan, 28 Feb, 31 Mar (month-end kept) = 3 x 100; then 10 Jun, Jul, Aug = 3 x 200
    expect((await account(id)).initialValuePaise, 3 * 10000 + 3 * 20000);
    final plans =
        await db.recurringTransactionsDao.getSchedulesByItem(profileId, id);
    expect(plans.every((p) => p.status == 'completed'), isTrue);
    final dates = (await (db.select(db.transactions)
              ..where((t) => t.financialItemId.equals(id)))
            .get())
        .map((t) => t.transactionDate)
        .toList()
      ..sort();
    expect(dates[2], DateTime(2025, 3, 31));
  });

  test('a stopped plan can be replaced by another amount and day', () async {
    final id = await db.transactionsDao.openSavingsAccount(
      profileId: profileId,
      subType: 'sss',
      name: 'SSS',
      openedOn: DateTime(2025, 1, 1),
      plan: SavingsPlan(amountPaise: 10000, first: DateTime(2025, 1, 5)),
    );
    await applyDueDepositTransactions(db,
        today: DateTime(2025, 3, 6)); // Jan-Mar
    final first =
        (await db.recurringTransactionsDao.getSchedulesByItem(profileId, id))
            .single;
    await db.transactionsDao.stopSavingsPlan(first.id);
    await db.transactionsDao.addSavingsPlan(
        id, SavingsPlan(amountPaise: 50000, first: DateTime(2025, 4, 20)));
    await applyDueDepositTransactions(db,
        today: DateTime(2025, 6, 25)); // Apr-Jun
    expect((await account(id)).initialValuePaise, 3 * 10000 + 3 * 50000);
  });
}
