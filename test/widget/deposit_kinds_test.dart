import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:finbalance/app.dart';
import 'package:finbalance/core/providers/database_provider.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('FD + offers FD, NSC and Bonds; a bond is half-yearly, min 1,000',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final pId = await db.profilesDao.createProfile(
        const FinancialProfilesCompanion(
            name: drift.Value('Eve'),
            relationship: drift.Value('Self'),
            isDefault: drift.Value(true)));
    await db.appSettingsDao.setSetting('active_profile_id', pId.toString());
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        hasSelectedInitialProfileProvider.overrideWith((ref) => true),
      ],
      child: const FinBalanceApp(),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, 'Assets'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Deposits').first);
    await tester.tap(find.text('Deposits').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Add'));
    await tester.pumpAndSettle();
    expect(find.text('Fixed Deposit (FD)'), findsOneWidget);
    expect(find.text('NSC'), findsWidgets);
    await tester.tap(find.widgetWithText(ListTile, 'Bonds'));
    await tester.pumpAndSettle();

    // Bond: 7 years fixed, min 1,000, no monthly plan, interest by hand.
    expect(find.text('Add Bond'), findsOneWidget);
    expect(find.textContaining('Set up monthly deduction'), findsNothing);
    expect(find.textContaining('(7 years)'), findsOneWidget);
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount invested (min ₹1,000)'),
        '500');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Minimum investment is ₹1,000'), findsOneWidget);
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount invested (min ₹1,000)'),
        '1500000');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final bond = (await db.select(db.financialItems).get()).single;
    expect(bond.subType, 'bond');
    expect(bond.initialValuePaise, 150000000);
    final years = (bond.maturityDate!.year - bond.startDate!.year);
    expect(years, 7);
    expect(await db.select(db.recurringTransactions).get(), isEmpty);
    // The chip followed the choice, so the new bond is on screen.
    expect(find.textContaining('Matures'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  });
}
