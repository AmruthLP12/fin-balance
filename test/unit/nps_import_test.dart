import 'dart:convert';

import 'package:drift/native.dart';
import 'package:finbalance/data/backup/backup_service.dart';
import 'package:finbalance/data/nps/nps_service.dart';
import 'package:finbalance/data/nps/nps_statement.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

/// Made-up numbers shaped like an NPS Transaction Statement.
const _plain = '''
Transaction Details
LIC PENSION FUND SCHEME - CENTRAL GOVT
Date Description Amount (in ₹) NAV Units
01-Apr-2026 Opening balance 100.0000
06-Apr-2026 By Contribution for March,2026 5,000.00 50.0000 100.0000
04-May-2026 By Arrear - DA ARREARS 250.50 51.0000 4.9118
10-May-2026 To Unit Redemption 100.00 51.0000 1.9608
05-Dec-2026 Closing Balance 204.9118
SBI PENSION FUND SCHEME - CENTRAL GOVT
Date Description Amount (in ₹) NAV Units
06-Apr-2026 By Contribution for March,2026 4,000.00 40.0000 100.0000
04-May-2026 By Arrear - DA ARREARS 200.00 41.0000 4.8780
''';

/// How the PDF reader really returns it: one character at a time.
String _spread(String t) => t.split('\n').map((l) {
      if (l.startsWith('Transaction') || !l.contains(RegExp(r'\d\d-|Date'))) {
        return l.split('').join(' ').replaceAll('   ', '   ');
      }
      // Cells run together: date, description, then amount NAV units.
      final m =
          RegExp(r'^(\S+) (.*?) ([\d,.]+) ([\d,.]+) ([\d,.]+)$').firstMatch(l);
      final s = m == null ? l : '${m[1]}${m[2]}${m[3]}${m[4]}${m[5]}';
      return s.split('').map((c) => c == ' ' ? '  ' : c).join(' ');
    }).join('\n');

void main() {
  for (final entry
      in {'plain': _plain, 'char by char': _spread(_plain)}.entries) {
    test('parses ${entry.key} text', () {
      final s = parseNpsStatement(entry.value);
      expect(s.map((e) => e.name), [
        'LIC PENSION FUND SCHEME - CENTRAL GOVT',
        'SBI PENSION FUND SCHEME - CENTRAL GOVT'
      ]);
      final lic = s.first;
      expect(lic.openingUnitsMicro, 1000000);
      expect(lic.rows.length, 2);
      expect(lic.ignored, 1); // the redemption
      expect(lic.rows.first.description, 'Contribution for March,2026');
      expect(lic.rows.first.amountPaise, 500000);
      expect(lic.rows.first.navMicro, 50000000);
      expect(lic.rows.first.unitsMicro, 1000000);
      expect(lic.rows.first.date, DateTime(2026, 4, 6));
      expect(lic.rows.last.description, 'Arrear - DA ARREARS');
      expect(lic.rows.last.amountPaise, 25050);
    });
  }

  test('groups by date and description, skips unmapped schemes', () {
    final s = parseNpsStatement(_plain);
    final both = groupStatement(s, {s[0].name: 'L', s[1].name: 'S'});
    expect(both.length, 2);
    expect(both.first.amountPaise, 900000);
    expect(both.first.parts.keys, {'L', 'S'});
    final one = groupStatement(s, {s[0].name: 'L', s[1].name: null});
    expect(one.first.amountPaise, 500000);
  });

  group('import and backup', () {
    late AppDatabase db;
    late NpsService svc;
    late int id;
    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      svc = NpsService(db);
      final profile = (await db.profilesDao.getAllProfiles()).first.id;
      id = await svc.createAccount(
          profileId: profile, name: 'NPS', percents: {'L': 5000, 'S': 5000});
    });
    tearDown(() => db.close());

    test('imports exact units, and the same file twice adds nothing', () async {
      final s = parseNpsStatement(_plain);
      final entries = groupStatement(s, {s[0].name: 'L', s[1].name: 'S'});
      var r = await svc.importEntries(id, entries);
      expect((r.imported, r.duplicates), (2, 0));
      final lots = await db.select(db.npsLots).get();
      expect(lots.length, 4);
      expect(lots.firstWhere((l) => l.schemeCode == 'S').unitsMicro, 1000000);
      var item = (await db.financialItemsDao.getItemById(id))!;
      expect(item.initialValuePaise, 500000 + 400000 + 25050 + 20000);
      r = await svc.importEntries(id, entries);
      expect((r.imported, r.duplicates), (0, 2));
      expect((await db.select(db.npsLots).get()).length, 4);
    });

    test('backup and restore keep NPS accounts, lots and last refresh',
        () async {
      final s = parseNpsStatement(_plain);
      await svc.importEntries(
          id, groupStatement(s, {s[0].name: 'L', s[1].name: 'S'}));
      await db.appSettingsDao
          .setSetting('nps_last_refresh', '2026-12-07T00:00:00Z');
      final bytes = await BackupService(db).export();

      final other = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(other.close);
      await BackupService(other).restore(bytes);
      expect((await other.select(other.npsLots).get()).length, 4);
      expect((await other.select(other.npsAllocations).get()).length, 2);
      expect(
          (await other.select(other.npsAllocations).get()).first.percent, 5000);
      expect(await other.appSettingsDao.getSetting('nps_last_refresh'),
          '2026-12-07T00:00:00Z');
    });

    test('a backup from before decimals (whole percents) is converted',
        () async {
      final doc = jsonDecode(utf8.decode(await BackupService(db).export()))
          as Map<String, dynamic>;
      doc['schemaVersion'] = 9;
      (doc['tables']['nps_allocations'] as List)
        ..[0]['percent'] = 50
        ..[1]['percent'] = 50;
      final other = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(other.close);
      await BackupService(other).restore(utf8.encode(jsonEncode(doc)));
      final a = await other.select(other.npsAllocations).get();
      expect(a.map((e) => e.percent), [5000, 5000]);
    });
  });
}
