import 'package:drift/native.dart';
import 'package:finbalance/core/providers/database_provider.dart';
import 'package:finbalance/core/theme/app_theme.dart';
import 'package:finbalance/data/nps/nps_service.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:finbalance/features/nps/nps_import_screen.dart';
import 'package:finbalance/features/nps/nps_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<AppDatabase> open(WidgetTester tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        npsServiceProvider.overrideWithValue(NpsService(db)),
      ],
      child: MaterialApp(
          theme: AppTheme.lightTheme, home: const NpsImportScreen()),
    ));
    return db;
  }

  Future<void> close(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await db.close();
  }

  testWidgets('without an NPS account it says to add one, ? explains',
      (tester) async {
    final db = await open(tester);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Add an NPS account first'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.help_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text('How the NPS import works'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    await close(tester, db);
  });

  testWidgets('with an account it offers the account and the PDF button',
      (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final profile = (await db.profilesDao.getAllProfiles()).first.id;
    await NpsService(db).createAccount(
        profileId: profile, name: 'My NPS', percents: {'E': 10000});
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        npsServiceProvider.overrideWithValue(NpsService(db)),
      ],
      child: MaterialApp(
          theme: AppTheme.lightTheme, home: const NpsImportScreen()),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Select statement PDF'), findsOneWidget);
    expect(find.text('My NPS'), findsOneWidget);
    await close(tester, db);
  });
}
