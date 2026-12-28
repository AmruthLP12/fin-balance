import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../../database/app_database.dart';
import 'backup_service.dart';
import 'drive_backup.dart';

/// Automatic backups: run when the app opens or returns to the foreground and
/// the chosen interval has passed (Android doesn't let an idle app run on a
/// timer). Settings live in the app settings table.
class AutoBackup {
  AutoBackup(this._db, {DriveBackup? drive, Future<Directory> Function()? dir})
      : drive = drive ?? DriveBackup(),
        _dir = dir ?? _defaultDir;

  final AppDatabase _db;
  final DriveBackup drive;
  final Future<Directory> Function() _dir;

  static const keepLocal = 5;
  static const intervals = <String, int>{
    'Daily': 1,
    'Weekly': 7,
    'Monthly': 30
  };

  static Future<Directory> _defaultDir() async {
    final base = await getApplicationDocumentsDirectory();
    return Directory('${base.path}/backups').create(recursive: true);
  }

  Future<String?> _get(String k) => _db.appSettingsDao.getSetting(k);
  Future<void> _set(String k, String v) => _db.appSettingsDao.setSetting(k, v);

  Future<bool> flag(String k) async => await _get(k) == 'true';
  Future<void> setFlag(String k, bool v) => _set(k, '$v');

  /// The Google account signed in for Drive (shown without asking Google).
  Future<String?> driveEmail() => _get('drive_email');
  Future<void> setDriveEmail(String? e) => _set('drive_email', e ?? '');

  static const localKey = 'autobackup_local';
  static const driveKey = 'autobackup_drive';

  Future<int> intervalDays() async =>
      int.tryParse(await _get('autobackup_days') ?? '') ?? 7;
  Future<void> setIntervalDays(int d) => _set('autobackup_days', '$d');

  Future<DateTime?> last(String which) async =>
      DateTime.tryParse(await _get('autobackup_last_$which') ?? '')?.toLocal();

  static String _name(DateTime t) {
    String p(int n) => n.toString().padLeft(2, '0');
    return 'finbalance_backup_${t.year}-${p(t.month)}-${p(t.day)}_${p(t.hour)}${p(t.minute)}.json';
  }

  // ---- phone (app folder) ----

  Future<List<File>> localFiles() async {
    final files = (await (await _dir()).list().toList())
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList()
      ..sort((a, b) => b.path.compareTo(a.path)); // names carry the date
    return files;
  }

  Future<void> backupLocal(Uint8List bytes) async {
    final now = DateTime.now();
    await File('${(await _dir()).path}/${_name(now)}').writeAsBytes(bytes);
    for (final old in (await localFiles()).skip(keepLocal)) {
      await old.delete();
    }
    await _set('autobackup_last_local', now.toUtc().toIso8601String());
  }

  // ---- Google Drive ----

  Future<void> backupDrive(Uint8List bytes) async {
    final now = DateTime.now();
    await drive.upload(_name(now), bytes);
    await _set('autobackup_last_drive', now.toUtc().toIso8601String());
  }

  /// Backs up now to every place that is switched on. Returns what was done.
  Future<List<String>> runNow({bool local = true, bool toDrive = true}) async {
    final bytes = await BackupService(_db).export();
    final done = <String>[];
    if (local) {
      await backupLocal(bytes);
      done.add('this phone');
    }
    if (toDrive) {
      await backupDrive(bytes);
      done.add('Google Drive');
    }
    return done;
  }

  bool _due(DateTime? last, int days) =>
      last == null || DateTime.now().difference(last) >= Duration(days: days);

  /// Called on app open / resume. Never throws: a failed backup is retried at
  /// the next open.
  Future<void> runIfDue() async {
    // Opening Google's account picker also "resumes" the app: don't start twice.
    if (_running) return;
    _running = true;
    try {
      await _runIfDue();
    } finally {
      _running = false;
    }
  }

  static bool _running = false;

  Future<void> _runIfDue() async {
    final days = await intervalDays();
    try {
      final local = await flag(localKey) && _due(await last('local'), days);
      final toDrive = await flag(driveKey) && _due(await last('drive'), days);
      if (!local && !toDrive) return;
      final bytes = await BackupService(_db).export();
      if (local) await backupLocal(bytes);
      if (toDrive) await backupDrive(bytes);
    } catch (_) {}
  }
}
