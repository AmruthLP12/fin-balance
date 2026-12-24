import 'package:finbalance/features/assets/widgets/category_summary_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _card({int? today}) => ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: CategorySummaryCard(
            title: 'Stocks & ETFs',
            holdingsLabel: '2 Holdings',
            investedPaise: 1200000, // ₹12,000
            currentPaise: 1500000000, // ₹1.5 crore
            todayPaise: today,
            irr: 12.34,
          ),
        ),
      ),
    );

void main() {
  testWidgets(
      'shows invested, value, overall and today P&L and IRR in short form',
      (tester) async {
    await tester.pumpWidget(_card(today: 250000));
    expect(find.text('STOCKS & ETFS SUMMARY'), findsOneWidget);
    for (final l in [
      'Invested',
      'Current value',
      'Overall P&L',
      "Today's P&L",
      'Overall IRR'
    ]) {
      expect(find.text(l), findsOneWidget);
    }
    expect(find.text('₹12K'), findsOneWidget);
    expect(find.text('₹1.5Cr'), findsOneWidget);
    expect(find.text('+₹2.5K'), findsNothing); // 2,500 is under 10K: full
    expect(find.text('+₹2,500.00'), findsOneWidget);
    expect(find.text('12.3%'), findsOneWidget);

    // the expand button shows full amounts
    await tester.tap(find.byIcon(Icons.unfold_more_rounded));
    await tester.pump();
    expect(find.text('₹12,000.00'), findsOneWidget);
    expect(find.text('₹12K'), findsNothing);
  });

  testWidgets('today shows a dash when there is no daily price',
      (tester) async {
    await tester.pumpWidget(_card());
    expect(find.text('—'), findsOneWidget);
  });
}
