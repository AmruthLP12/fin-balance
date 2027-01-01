import 'package:finbalance/core/widgets/full_screen_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ranges, returns view, drag, pick and fit in landscape',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 780);
    addTearDown(tester.view.reset);
    // 800 days, price 100 rising by 1 a day.
    final points = [
      for (var i = 0; i < 800; i++)
        (date: DateTime(2025, 1, 1 + i), value: 100.0 + i)
    ];
    await tester.pumpWidget(MaterialApp(
      home: FullScreenChart(
          title: 'Fund', priceLabel: 'NAV', points: points, averageBuy: 150),
    ));

    // 1Y is the start: days 434..799.
    expect(find.textContaining('Low ₹534.00'), findsOneWidget);
    await tester.tap(find.text('ALL'));
    await tester.pump();
    expect(find.textContaining('Return +799.00%'), findsOneWidget);

    await tester.tap(find.text('1M'));
    await tester.tap(find.text('Returns %'));
    await tester.pump();
    expect(find.textContaining('+3.45%'), findsWidgets); // 869 -> 899

    // Dragging right shows older days and drops the range highlight.
    final chart = find.byWidgetPredicate(
        (w) => w is GestureDetector && w.onScaleUpdate != null);
    await tester.drag(chart, const Offset(200, 0));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('High ₹899.00'), findsNothing);
    expect(
        tester
            .widgetList<ChoiceChip>(find.byType(ChoiceChip))
            .where((c) => c.selected)
            .length,
        3); // Returns %, High / Low, My avg price

    await tester.tapAt(tester.getCenter(chart));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(780, 360);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
