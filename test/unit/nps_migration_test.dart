import 'dart:io';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('phone already at version 9 without NPS tables', () async {
    final dir = Directory.systemTemp.createTempSync();
    final file = File('${dir.path}/t.db');
    var db = AppDatabase.forTesting(NativeDatabase(file));
    await db.select(db.financialProfiles).get();
    await db.customStatement('DROP TABLE nps_lots');
    await db.customStatement('DROP TABLE nps_allocations');
    await db.customStatement('DROP TABLE nps_schemes');
    await db.customStatement('PRAGMA user_version = 9');
    await db.close();
    db = AppDatabase.forTesting(NativeDatabase(file));
    expect(await db.select(db.npsSchemes).get(), isEmpty);
    expect(await db.select(db.npsAllocations).get(), isEmpty);
    await db.close();
    dir.deleteSync(recursive: true);
  });

  test('upgrade from 9 turns whole percents into hundredths', () async {
    final dir = Directory.systemTemp.createTempSync();
    final file = File('${dir.path}/t.db');
    var db = AppDatabase.forTesting(NativeDatabase(file));
    final profile = (await db.profilesDao.getAllProfiles()).first.id;
    final id = await db.financialItemsDao.insertItem(FinancialItemsCompanion(
        profileId: Value(profile),
        name: const Value('NPS'),
        itemType: const Value('asset'),
        subType: const Value('nps'),
        categoryId: const Value(1)));
    await db.customStatement(
        "INSERT INTO nps_allocations (item_id, scheme_code, percent) VALUES ($id, 'E', 60), ($id, 'G', 40)");
    await db.customStatement('PRAGMA user_version = 9');
    await db.close();
    db = AppDatabase.forTesting(NativeDatabase(file));
    final rows = await db.select(db.npsAllocations).get();
    expect(rows.map((r) => r.percent).toList()..sort(), [4000, 6000]);
    await db.close();
    dir.deleteSync(recursive: true);
  });
}
