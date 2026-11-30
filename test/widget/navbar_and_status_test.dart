import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:finbalance/app.dart';
import 'package:finbalance/core/providers/database_provider.dart';
import 'package:finbalance/core/providers/status_bar_provider.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Future<(AppDatabase, int)> _db(WidgetTester tester) async {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  addTearDown(db.close);
  final pId = await db.profilesDao.createProfile(
      const FinancialProfilesCompanion(
          name: drift.Value('Eve'),
          relationship: drift.Value('Self'),
          isDefault: drift.Value(true)));
  await db.appSettingsDao.setSetting('active_profile_id', pId.toString());
  return (db, pId);
}

Future<void> _boot(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      hasSelectedInitialProfileProvider.overrideWith((ref) => true),
    ],
    child: const FinBalanceApp(),
  ));
  await tester.pumpAndSettle();
}

Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('status bar setting defaults on and persists', (tester) async {
    final (db, _) = await _db(tester);
    await _boot(tester, db);
    final container =
        ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
    expect(container.read(hideStatusBarProvider), true);
    await container.read(hideStatusBarProvider.notifier).set(false);
    expect(await db.appSettingsDao.getSetting('hide_status_bar'), 'false');
    await _end(tester);
  });

  testWidgets(
      'lent, borrowed and loan pages show interest and this-month cards',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final (db, pId) = await _db(tester);
    // ₹1,00,000 at 2% a month = ₹2,000 a month, both ways.
    await db.transactionsDao.openPersonalDebt(
        profileId: pId,
        lent: true,
        person: 'Ravi',
        amountPaise: 10000000,
        date: DateTime.now(),
        rateBasisPoints: 200,
        ratePeriod: 'monthly');
    await db.transactionsDao.openPersonalDebt(
        profileId: pId,
        lent: false,
        person: 'Sita',
        amountPaise: 5000000,
        date: DateTime.now(),
        rateBasisPoints: 200,
        ratePeriod: 'monthly');
    await _boot(tester, db);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Assets'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lent to Others'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lent to Others'));
    await tester.pumpAndSettle();
    expect(find.text('INTEREST RECEIVING / MONTH'), findsOneWidget);
    expect(find.text('₹2,000.00'), findsOneWidget);
    expect(find.text('LENT THIS MONTH'), findsOneWidget);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Liabilities'));
    await tester.pumpAndSettle();
    expect(find.text('LOANS TAKEN THIS MONTH'), findsOneWidget);
    expect(find.text('EMI TOTAL / MONTH'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Other Borrowings'));
    await tester.pumpAndSettle();
    expect(find.text('INTEREST PAYING / MONTH'), findsOneWidget);
    expect(find.text('BORROWED THIS MONTH'), findsOneWidget);
    expect(find.text('₹1,000.00'), findsOneWidget); // 2% of ₹50,000

    await _end(tester);
  });
}
