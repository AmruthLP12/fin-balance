import 'package:drift/native.dart';
import 'package:finbalance/core/providers/database_provider.dart';
import 'package:finbalance/core/providers/text_style_provider.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('font and size are saved, restored and reset', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    ProviderContainer make() =>
        ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);

    final a = make();
    await a.read(textStyleProvider.notifier).set(font: 'Serif', size: 'Large');
    expect(a.read(textStyleProvider).family, 'serif');
    expect(a.read(textStyleProvider).scale, 1.15);

    final b = make(); // a fresh start reads what was saved
    b.read(textStyleProvider);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(b.read(textStyleProvider).font, 'Serif');
    expect(b.read(textStyleProvider).size, 'Large');

    await b.read(textStyleProvider.notifier).reset();
    expect(b.read(textStyleProvider).isDefault, true);
    expect(b.read(textStyleProvider).family, isNull);
  });
}
