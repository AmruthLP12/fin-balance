import 'package:drift/native.dart';
import 'package:finbalance/core/providers/database_provider.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:finbalance/features/personal_debt/flow_status_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Lent card: only this month counts, interest month and overall',
      (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final now = DateTime.now();
    final thisMonth = DateTime(now.year, now.month, 1);
    final nextMonth = DateTime(now.year, now.month + 1, 5);
    final lastMonth = DateTime(now.year, now.month - 1, 5);

    final items = (await tester.runAsync(() async {
      final a = await db.transactionsDao.openPersonalDebt(
          profileId: 1,
          lent: true,
          person: 'Ravi',
          amountPaise: 1000000,
          date: thisMonth,
          rateBasisPoints: 200);
      // dated next month: must not show as lent this month
      await db.transactionsDao.openPersonalDebt(
          profileId: 1,
          lent: true,
          person: 'Future',
          amountPaise: 250000,
          date: nextMonth,
          rateBasisPoints: 200);
      await db.transactionsDao.recordPersonalEntry(
          itemId: a, interest: true, amountPaise: 20000, date: thisMonth);
      await db.transactionsDao.recordPersonalEntry(
          itemId: a, interest: true, amountPaise: 30000, date: lastMonth);
      return db.financialItemsDao.getItemsByProfile(1);
    }))!;

    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp(
          home: Scaffold(
              body: FlowStatusCard(kind: FlowKind.lent, items: items))),
    ));
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump();
    }

    String valueUnder(String label) {
      final col = find.ancestor(
          of: find.text(label.toUpperCase()), matching: find.byType(Column));
      return (tester
              .widgetList<Text>(
                  find.descendant(of: col.first, matching: find.byType(Text)))
              .toList()[1])
          .data!;
    }

    expect(valueUnder('Lent this month'), contains('10,000.00'));
    expect(valueUnder('Interest earned this month'), contains('200.00'));
    expect(valueUnder('Interest earned overall'), contains('500.00'));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('Borrowings card: ongoing, borrowed and repaid till now',
      (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final now = DateTime.now();
    final d = DateTime(now.year, now.month, 1);

    final items = (await tester.runAsync(() async {
      final a = await db.transactionsDao.openPersonalDebt(
          profileId: 1,
          lent: false,
          person: 'Amma',
          amountPaise: 150000,
          date: DateTime(now.year, now.month - 2, 3));
      await db.transactionsDao.openPersonalDebt(
          profileId: 1,
          lent: false,
          person: 'Friend',
          amountPaise: 50000,
          date: d);
      await db.transactionsDao.recordPersonalEntry(
          itemId: a, interest: false, amountPaise: 30000, date: d);
      return db.financialItemsDao.getItemsByProfile(1, status: '');
    }))!;

    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp(
          home: Scaffold(
              body: FlowStatusCard(kind: FlowKind.borrowed, items: items))),
    ));
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump();
    }

    String valueUnder(String label) {
      final col = find.ancestor(
          of: find.text(label.toUpperCase()), matching: find.byType(Column));
      return tester
          .widgetList<Text>(
              find.descendant(of: col.first, matching: find.byType(Text)))
          .toList()[1]
          .data!;
    }

    expect(valueUnder('Ongoing borrowing (2)'), contains('1,700.00'));
    expect(valueUnder('Borrowed till now'), contains('2,000.00'));
    expect(valueUnder('Repaid till now'), contains('300.00'));
    expect(valueUnder('Borrowed this month'), contains('500.00'));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
