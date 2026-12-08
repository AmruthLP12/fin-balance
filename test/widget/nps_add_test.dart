import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:finbalance/app.dart';
import 'package:finbalance/core/providers/database_provider.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('NPS + opens the Add NPS form', (tester) async {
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

    final chip = find.widgetWithText(ChoiceChip, 'NPS / APY');
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Add NPS / APY'));
    await tester.pumpAndSettle();
    expect(find.text('Add scheme'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  });
}
