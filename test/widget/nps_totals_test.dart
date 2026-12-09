import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:finbalance/core/providers/database_provider.dart';
import 'package:finbalance/core/theme/app_theme.dart';
import 'package:finbalance/data/nps/nps_service.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:finbalance/features/nps/nps_details_screen.dart';
import 'package:finbalance/features/nps/nps_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Totals tab shows each scheme\'s invested, units and value',
      (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final svc = NpsService(db);
    final profile = (await db.profilesDao.getAllProfiles()).first.id;
    await db.into(db.npsSchemes).insert(NpsSchemesCompanion.insert(
        code: 'E', name: 'Equity Fund', navMicro: const Value(50000000)));
    final id = await svc
        .createAccount(profileId: profile, name: 'APY', percents: {'E': 10000});
    await svc.addContribution(
        itemId: id,
        amountPaise: 100000,
        date: DateTime(2026, 5, 1),
        navs: {'E': 40000000});
    await svc.recalc(id);
    await tester.binding.setSurfaceSize(const Size(420, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        npsServiceProvider.overrideWithValue(svc),
      ],
      child: MaterialApp(
          theme: AppTheme.lightTheme, home: NpsDetailsScreen(itemId: id)),
    ));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.text('Totals'));
    await tester.pumpAndSettle();
    expect(find.text('Equity Fund'), findsWidgets);
    expect(find.text('Latest NAV'), findsOneWidget);
    expect(find.text('50.0000'), findsOneWidget);
    expect(find.text('25.0000'), findsOneWidget); // 1000 / 40 units
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await db.close();
  });
}
