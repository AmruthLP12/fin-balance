import 'package:finbalance/features/assets/screens/stock_search_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('without a price service the search says so', (tester) async {
    await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: StockSearchScreen())));
    expect(find.text('Price service not set up'), findsOneWidget);
  });
}
