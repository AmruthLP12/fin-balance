import 'package:finbalance/core/widgets/entry_ledger.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('financial year runs April to March', () {
    expect(financialYearOf(DateTime(2026, 3, 31)), 2025);
    expect(financialYearOf(DateTime(2026, 4, 1)), 2026);
    expect(financialYearLabel(2025), 'FY 2025-26');
    expect(financialYearLabel(2099), 'FY 2099-00');
  });

  testWidgets('groups by FY, splits invested/interest, filters',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: EntryLedger(entries: [
            LedgerEntry(
                date: DateTime(2026, 5, 1),
                interest: false,
                title: 'Deposit',
                amountPaise: 100000),
            LedgerEntry(
                date: DateTime(2026, 1, 1),
                interest: true,
                title: 'Interest credited',
                amountPaise: 5000),
            LedgerEntry(
                date: DateTime(2025, 6, 1),
                interest: false,
                title: 'Deposit',
                amountPaise: 200000),
          ]),
        ),
      ),
    ));
    // Each FY header shows how many entries it holds.
    expect(find.textContaining(RegExp(r'FY 2026-27 \(\d+\)')), findsOneWidget);
    expect(find.textContaining(RegExp(r'FY 2025-26 \(\d+\)')), findsWidgets);
    expect(find.text('Deposit'), findsNWidgets(2));

    await tester.tap(find.text('Interest').first);
    await tester.pumpAndSettle();
    expect(find.text('Deposit'), findsNothing);
    expect(find.text('Interest credited'), findsOneWidget);

    // Year filter: only FY 2025-26 left of the interest entry's year.
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All years'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('FY 2026-27 (').last);
    await tester.pumpAndSettle();
    expect(find.text('Deposit'), findsOneWidget);
    expect(find.text('Interest credited'), findsNothing);
  });
}
