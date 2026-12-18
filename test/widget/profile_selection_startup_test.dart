import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finbalance/app.dart';
import 'package:finbalance/core/providers/database_provider.dart';
import 'package:finbalance/core/widgets/finbalance_logo.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:drift/drift.dart' as drift;

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.profilesDao.createProfile(
      const FinancialProfilesCompanion(
        name: drift.Value('John Doe'),
        relationship: drift.Value('Self'),
        isDefault: drift.Value(true),
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets(
      'Cold startup boots on ProfileSelectionScreen before dashboard loading',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
        ],
        child: const FinBalanceApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify startup screen family overview & profile card
    expect(find.text('Family-Wide Financial Overview'), findsOneWidget);
    expect(find.textContaining('FAMILY PROFILES'), findsOneWidget);
    expect(find.text('John Doe'), findsOneWidget);
    expect(find.text('Manage Family Profiles'), findsOneWidget);
    // P&L and today's P&L on the family card and on each member's card.
    expect(find.text('Profit / Loss'), findsOneWidget);
    expect(find.text('Overall P&L'), findsWidgets);
    expect(find.text("Today's P&L"), findsWidgets);

    // The eye icon masks the amounts and the choice is remembered.
    expect(find.text('₹ ••••••'), findsNothing);
    await tester.tap(find.byTooltip('Hide amounts'));
    await tester.pumpAndSettle();
    expect(find.text('₹ ••••••'), findsWidgets);
    expect(await db.appSettingsDao.getSetting('hide_amounts'), 'true');
    await tester.tap(find.byTooltip('Show amounts'));
    await tester.pumpAndSettle();
    expect(find.text('₹ ••••••'), findsNothing);

    // Tap Profile Card
    await tester.tap(find.text('John Doe'));
    await tester.pumpAndSettle();

    // Verify transition to main scaffold
    expect(find.byType(FinBalanceLogo), findsWidgets);
    expect(find.text('Overview'), findsOneWidget);
    expect(
        find.widgetWithText(NavigationDestination, 'Assets'), findsOneWidget);

    // Allow stream cancellation timers to complete
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  });
}
