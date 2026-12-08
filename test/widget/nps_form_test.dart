import 'package:drift/native.dart';
import 'package:finbalance/core/providers/database_provider.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:finbalance/core/theme/app_theme.dart';
import 'package:finbalance/data/nps/nps_service.dart';
import 'package:finbalance/features/nps/nps_form.dart';
import 'package:finbalance/features/nps/nps_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Fake extends NpsNavClient {
  @override
  Future<List<({String code, String name, int? navMicro})>> schemes() async => [
        (code: 'E', name: 'SBI Equity', navMicro: 50000000),
        (code: 'G', name: 'SBI Gilt', navMicro: 20000000),
      ];
}

void main() {
  testWidgets('Add NPS form shows its fields', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    await tester.binding.setSurfaceSize(const Size(500, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        npsServiceProvider.overrideWithValue(NpsService(db, client: _Fake())),
      ],
      child:
          MaterialApp(theme: AppTheme.lightTheme, home: const NpsFormScreen()),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Add NPS / APY'), findsOneWidget);
    expect(find.text('Add scheme'), findsOneWidget);
    expect(find.text('Account name'), findsOneWidget);
    expect(find.textContaining('APY'), findsWidgets);
    await tester.enterText(find.byType(TextField).first, 'APY');
    await tester.tap(find.text('Add scheme'));
    await tester.pumpAndSettle();
    expect(find.text('SBI Equity'), findsOneWidget);
    await tester.tap(find.text('SBI Equity'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '33.5');
    await tester.tap(find.text('Add scheme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SBI Gilt'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '66.5');
    await tester.pump();
    expect(find.text('Total 100%'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(await db.select(db.npsAllocations).get(), hasLength(2));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await db.close();
  });
}
