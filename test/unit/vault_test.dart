import 'dart:io';

import 'package:finbalance/data/vault/vault_service.dart';
import 'package:finbalance/features/vault/vault_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// File I/O runs on the real event loop, so alternate real waits with pumps.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump();
  }
}

void main() {
  late File file;
  late VaultService svc;
  setUp(() {
    file = File('${Directory.systemTemp.createTempSync('vault').path}/v.enc');
    svc = VaultService(
        file: Future.value(file), key: () async => List.filled(32, 7));
  });

  test('saved logins are encrypted on disk and read back', () async {
    await svc.save([
      VaultEntry(
          id: '1', name: 'Zerodha', username: 'amruth', password: 'S3cret!pw')
    ]);
    final raw = String.fromCharCodes(await file.readAsBytes());
    expect(raw.contains('S3cret'), isFalse);
    expect(raw.contains('Zerodha'), isFalse);
    final back = await svc.load();
    expect(back.single.password, 'S3cret!pw');
  });

  test('a different key cannot read the file', () async {
    await svc.save([VaultEntry(id: '1', name: 'x', password: 'p')]);
    final other = VaultService(
        file: Future.value(file), key: () async => List.filled(32, 9));
    expect(other.load(), throwsA(anything));
  });

  testWidgets('locked until unlocked; password hidden until the eye is tapped',
      (tester) async {
    await tester.runAsync(() => svc
        .save([VaultEntry(id: '1', name: 'Zerodha', password: 'S3cret!pw')]));
    var allow = false;
    await tester.pumpWidget(MaterialApp(
        home: VaultScreen(service: svc, unlock: () async => allow)));
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(find.text('Zerodha'), findsNothing);
    expect(find.text('Unlock'), findsOneWidget);

    allow = true;
    await tester.tap(find.text('Unlock'));
    await settle(tester);
    expect(find.text('Zerodha'), findsOneWidget);
    expect(find.text('S3cret!pw'), findsNothing);
    await tester.tap(find.byTooltip('Show Password'));
    await tester.pump();
    expect(find.text('S3cret!pw'), findsOneWidget);
    await tester.tap(find.byTooltip('Hide Password'));
    await tester.pump();
    expect(find.text('S3cret!pw'), findsNothing);

    await tester.tap(find.byTooltip('Lock'));
    await tester.pump();
    expect(find.text('Zerodha'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('adding a login opens a full screen form and saves it',
      (tester) async {
    await tester.pumpWidget(
        MaterialApp(home: VaultScreen(service: svc, unlock: () async => true)));
    await settle(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Add login'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Groww');
    await tester.enterText(find.widgetWithText(TextField, 'Password'), 'pw1');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await settle(tester);
    expect(find.text('Groww'), findsOneWidget);
    final saved = await tester.runAsync(svc.load);
    expect(saved!.single.password, 'pw1');
    await tester.pumpWidget(const SizedBox());
  });
}
