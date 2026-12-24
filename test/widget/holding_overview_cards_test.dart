import 'package:finbalance/database/app_database.dart';
import 'package:finbalance/features/assets/widgets/holding_overview_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows units in hand, units redeemed and short / long term gains',
      (tester) async {
    final bought = DateTime.now().subtract(const Duration(days: 400));
    final t = Transaction(
      id: 1,
      profileId: 1,
      transactionType: 'investment_purchase',
      categoryId: 1,
      transactionDate: bought,
      amountPaise: 100000,
      chargesPaise: 0,
      unitsMicroUnits: 10 * 1000000,
      unitPriceMicroPaise: 100000000,
      source: 'manual',
      createdAt: bought,
      updatedAt: bought,
    );
    final holding = FinancialItem(
      id: 1,
      profileId: 1,
      name: 'TCS',
      itemType: 'asset',
      subType: 'stock',
      categoryId: 1,
      status: 'active',
      initialValuePaise: 100000,
      currentValuationPaise: 120000,
      unitCountMicroUnits: 10 * 1000000,
      createdAt: bought,
      updatedAt: bought,
    );
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: HoldingOverviewCards(
      holding: holding,
      transactions: [t],
      unitName: 'Shares',
      decimals: 0,
    )))));
    expect(find.text('Shares in hand'), findsOneWidget);
    expect(find.text('Shares redeemed'), findsOneWidget);
    expect(find.text('Capital gains'), findsOneWidget);
    expect(find.text('Nothing sold yet.'), findsOneWidget);
    // all 10 shares are past 365 days: long term, +₹200 unrealised
    expect(find.text('LONG TERM · UNREALISED'), findsOneWidget);
    expect(find.textContaining('200'), findsWidgets);
  });
}
