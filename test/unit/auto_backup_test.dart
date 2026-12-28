import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:finbalance/data/backup/auto_backup.dart';
import 'package:finbalance/data/backup/backup_service.dart';
import 'package:finbalance/data/backup/drive_backup.dart';
import 'package:finbalance/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeDrive extends DriveBackup {
  final uploaded = <String>[];
  @override
  Future<void> upload(String name, Uint8List bytes) async => uploaded.add(name);
}

void main() {
  late AppDatabase db;
  late Directory dir;
  late _FakeDrive drive;
  late AutoBackup auto;
  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    dir = await Directory.systemTemp.createTemp('backups');
    drive = _FakeDrive();
    auto = AutoBackup(db, drive: drive, dir: () async => dir);
  });
  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  test('nothing happens until a backup is switched on', () async {
    await auto.runIfDue();
    expect(await auto.localFiles(), isEmpty);
    expect(drive.uploaded, isEmpty);
  });

  test('backs up when due, then waits for the interval', () async {
    await auto.setFlag(AutoBackup.localKey, true);
    await auto.setFlag(AutoBackup.driveKey, true);
    await auto.setIntervalDays(7);
    await auto.runIfDue();
    expect((await auto.localFiles()).length, 1);
    expect(drive.uploaded.length, 1);
    await auto.runIfDue(); // just done: not due again
    expect((await auto.localFiles()).length, 1);
    expect(drive.uploaded.length, 1);

    // a week later it is due again
    final old = DateTime.now().subtract(const Duration(days: 8));
    await db.appSettingsDao
        .setSetting('autobackup_last_drive', old.toUtc().toIso8601String());
    await auto.runIfDue();
    expect(drive.uploaded.length, 2);
  });

  test('two checks at once (app resumes while a dialog opens) back up once',
      () async {
    await auto.setFlag(AutoBackup.driveKey, true);
    await Future.wait([auto.runIfDue(), auto.runIfDue(), auto.runIfDue()]);
    expect(drive.uploaded.length, 1);
  });

  test('keeps the newest 5 phone copies, and one restores', () async {
    for (var i = 0; i < 7; i++) {
      await File('${dir.path}/finbalance_backup_2026-01-0${i + 1}_1000.json')
          .writeAsString('x');
    }
    await auto.backupLocal(await BackupService(db).export());
    final files = await auto.localFiles();
    expect(files.length, AutoBackup.keepLocal);
    final restored = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(restored.close);
    expect(
        await BackupService(restored).restore(await files.first.readAsBytes()),
        greaterThan(0)); // newest file is the real backup
  });
}
