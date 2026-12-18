import 'package:drift/native.dart';
import 'package:finbalance/core/providers/database_provider.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:finbalance/features/insurance/insurance_form.dart';
import 'package:finbalance/features/savings/savings_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('add a policy, premium is posted, details page shows the entries',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => InsuranceFormScreen.show(context),
              child: const Text('Open form'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();

    // required fields
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Enter the company name'), findsOneWidget);
    expect(find.text('Enter the policy number'), findsOneWidget);
    expect(find.text('Enter the premium amount'), findsOneWidget);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Name of the company'), 'HDFC Life');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Policy number'), 'P-778');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Premium amount'), '12000');
    await tester.tap(find.text('Save'));
    await settle(tester);

    final items = (await tester.runAsync(
        () => db.financialItemsDao.getItemsByProfile(1, itemType: 'asset')))!;
    final item = items.single;
    expect(item.subType, 'insurance');
    expect(item.name, 'HDFC Life');
    expect(item.externalCode, 'P-778');
    expect(item.initialValuePaise, 1200000); // the first premium is today

    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp(home: SavingsDetailsScreen(itemId: item.id)),
    ));
    await settle(tester);
    expect(find.text('Premium paid'), findsWidgets);
    expect(find.text('P-778'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Bonus'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Interest'), findsOneWidget);

    // the premium can be edited and deleted from its menu
    await tester.tap(find.byIcon(Icons.more_vert_rounded).last);
    await tester.pumpAndSettle();
    expect(find.text('Edit entry'), findsOneWidget);
    expect(find.text('Delete entry'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('Money back policy type shows its fields and checks them',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => InsuranceFormScreen.show(context),
              child: const Text('Open form'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();

    // Normal by default: no money back fields
    expect(find.text('Money back amount'), findsNothing);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Name of the company'), 'LIC');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Policy number'), 'P-1');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Premium amount'), '10000');

    await tester.ensureVisible(find.text('Normal'));
    await tester.tap(find.text('Normal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Money back').last);
    await tester.pumpAndSettle();

    expect(find.text('Refund from (date)'), findsOneWidget);
    expect(find.text('Every'), findsOneWidget);
    expect(find.text('Years'), findsOneWidget);
    expect(find.text('Money back amount'), findsOneWidget);

    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Pick the date of the first refund'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
  });
}
