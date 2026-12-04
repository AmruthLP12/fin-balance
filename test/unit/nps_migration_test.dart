import 'dart:io';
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
}
