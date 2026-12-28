import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finbalance/core/providers/database_provider.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:finbalance/features/overview/widgets/support_prompt_card.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> pump(WidgetTester t) async {
    await t.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp(home: Scaffold(body: SupportPromptCard(key: UniqueKey()))),
    ));
    await t.runAsync<void>(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump();
  }

  testWidgets('hidden at first, shown after two weeks, gone once dismissed',
      (t) async {
    await pump(t);
    expect(find.text('Enjoying FinBalance?'), findsNothing);

    await t.runAsync<void>(() => db.appSettingsDao.setSetting(
        'support_first_seen',
        DateTime.now()
            .toUtc()
            .subtract(const Duration(days: 15))
            .toIso8601String()));
    await pump(t);
    expect(find.text('Enjoying FinBalance?'), findsOneWidget);

    await t.tap(find.text('Not now'));
    await t.pump();
    expect(find.text('Enjoying FinBalance?'), findsNothing);

    await pump(t);
    expect(find.text('Enjoying FinBalance?'), findsNothing);
  });
}
