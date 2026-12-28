import 'package:drift/native.dart';
import 'package:finbalance/data/assets/money_back_plan.dart';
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

  test('money back is not added to the policy value; the heal fixes old values',
      () async {
    final id = await open(SavingsPlan(
        amountPaise: 100000, first: DateTime(2026, 1, 1), frequency: 'yearly'));
    await db.transactionsDao.recordSavingsEntry(
        itemId: id,
        type: 'bonus_received',
        amountPaise: 5000,
        date: DateTime(2026, 6, 1));
    await db.transactionsDao.recordSavingsEntry(
        itemId: id,
        type: 'money_back_received',
        amountPaise: 20000,
        date: DateTime(2026, 7, 1));
    var item = (await db.financialItemsDao.getItemById(id))!;
    final paid = item.initialValuePaise;
    expect(item.currentValuationPaise, paid + 5000); // bonus only

    // a value saved by an older version, with the money back included
    await db.financialItemsDao
        .updateItem(item.copyWith(currentValuationPaise: paid + 25000));
    await db.healInsuranceValue();
    item = (await db.financialItemsDao.getItemById(id))!;
    expect(item.currentValuationPaise, paid + 5000);
  });

  test('term insurance shows its premiums (left out of overview totals)',
      () async {
    final id = await db.transactionsDao.openSavingsAccount(
      profileId: profile,
      subType: 'insurance',
      name: 'Term',
      openedOn: DateTime(2026, 1, 1),
      term: true,
      plan: SavingsPlan(
          amountPaise: 100000,
          first: DateTime(2026, 1, 1),
          frequency: 'yearly'),
    );
    await applyDueDepositTransactions(db, today: DateTime(2026, 12, 1));
    final item = (await db.financialItemsDao.getItemById(id))!;
    expect(item.interestRateType, 'term');
    expect(item.isTermInsurance, true);
    expect(item.initialValuePaise, 100000); // the card shows the premiums
    expect(item.currentValuationPaise, 100000);

    // a term policy saved by 0.49.0 held 0: opening the app fills it in
    await db.financialItemsDao.updateItem(
        item.copyWith(initialValuePaise: 0, currentValuationPaise: 0));
    await db.healInsuranceValue();
    expect((await db.financialItemsDao.getItemById(id))!.currentValuationPaise,
        100000);
  });

  group('money back', () {
    Future<int> policy(MoneyBackPlan? mb, {DateTime? validTill}) =>
        db.transactionsDao.openSavingsAccount(
          profileId: profile,
          subType: 'insurance',
          name: 'Jeevan',
          openedOn: DateTime(2020, 1, 15),
          maturityDate: validTill,
          moneyBack: mb,
        );

    Future<List<Transaction>> back(int id) async => (await entries(id))
        .where((t) => t.transactionType == 'money_back_received')
        .toList();

    test('every 5 years from the first date, up to the valid-until date',
        () async {
      final id = await policy(
          MoneyBackPlan(
              amountPaise: 2500000,
              first: DateTime(2025, 1, 15),
              every: 5,
              unit: MoneyBackUnit.years,
              until: DateTime(2035, 1, 15)),
          validTill: DateTime(2035, 1, 15));
      expect(
          await applyDueDepositTransactions(db, today: DateTime(2026, 12, 18)),
          1); // 2025 only
      expect((await back(id)).map((t) => t.transactionDate),
          [DateTime(2025, 1, 15)]);
      await applyDueDepositTransactions(db, today: DateTime(2040, 1, 1));
      expect((await back(id)).map((t) => t.transactionDate).toSet(), {
        DateTime(2025, 1, 15),
        DateTime(2030, 1, 15),
        DateTime(2035, 1, 15)
      });
      final item = (await db.financialItemsDao.getItemById(id))!;
      expect(item.currentValuationPaise,
          0); // refunds are cash back: not part of the value
      expect(item.initialValuePaise, 0); // not premiums
    });

    test('every 90 days and every 6 months', () async {
      final days = await policy(
          MoneyBackPlan(
              amountPaise: 100000,
              first: DateTime(2026, 1, 1),
              every: 90,
              unit: MoneyBackUnit.days,
              until: DateTime(2026, 12, 31)),
          validTill: DateTime(2026, 12, 31));
      final months = await policy(
          MoneyBackPlan(
              amountPaise: 100000,
              first: DateTime(2026, 1, 31),
              every: 6,
              unit: MoneyBackUnit.months,
              until: DateTime(2026, 12, 31)),
          validTill: DateTime(2026, 12, 31));
      await applyDueDepositTransactions(db, today: DateTime(2026, 12, 18));
      expect(
          (await back(days)).map((t) => t.transactionDate).toSet(),
          {
            DateTime(2026, 1, 1),
            DateTime(2026, 4, 1),
            DateTime(2026, 6, 30),
            DateTime(2026, 9, 28),
            DateTime(2026, 12, 27) // after today: not yet
          }.where((d) => !d.isAfter(DateTime(2026, 12, 18))).toSet());
      expect((await back(months)).map((t) => t.transactionDate).toSet(),
          {DateTime(2026, 1, 31), DateTime(2026, 7, 31)});
    });

    test('needs a valid-until date and a sane first date', () async {
      expect(
          () => policy(MoneyBackPlan(
              amountPaise: 1,
              first: DateTime(2025, 1, 1),
              every: 1,
              unit: MoneyBackUnit.years)),
          throwsArgumentError);
      expect(
          () => policy(
              MoneyBackPlan(
                  amountPaise: 1,
                  first: DateTime(2030, 1, 1),
                  every: 1,
                  unit: MoneyBackUnit.years),
              validTill: DateTime(2029, 1, 1)),
          throwsArgumentError);
    });

    test('a number of refunds ends the plan, whatever the valid-until date',
        () async {
      final id = await policy(
          MoneyBackPlan(
              amountPaise: 100000,
              first: DateTime(2025, 1, 15),
              every: 1,
              unit: MoneyBackUnit.years,
              installments: 3),
          validTill: null);
      await applyDueDepositTransactions(db, today: DateTime(2040, 1, 1));
      expect((await back(id)).map((t) => t.transactionDate).toSet(), {
        DateTime(2025, 1, 15),
        DateTime(2026, 1, 15),
        DateTime(2027, 1, 15)
      });
    });

    test('a refund can be edited and deleted like any entry', () async {
      final id = await policy(
          MoneyBackPlan(
              amountPaise: 100000,
              first: DateTime(2026, 1, 1),
              every: 1,
              unit: MoneyBackUnit.years,
              until: DateTime(2026, 12, 31)),
          validTill: DateTime(2026, 12, 31));
      await applyDueDepositTransactions(db, today: DateTime(2026, 12, 18));
      final t = (await back(id)).single;
      await db.transactionsDao.updateSavingsEntry(
          transactionId: t.id, amountPaise: 150000, date: t.transactionDate);
      expect((await back(id)).single.amountPaise, 150000);
      await db.transactionsDao.deleteSavingsEntry(t.id);
      expect(await back(id), isEmpty);
    });
  });
}
