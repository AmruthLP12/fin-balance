import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatting/date_formatter.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/fin_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../data/backup/auto_backup.dart';
import '../../../data/backup/backup_service.dart';
import '../../../data/backup/drive_backup.dart';

/// Automatic backups to this phone and to the user's Google Drive, and restore
/// from either.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  late final AutoBackup _auto =
      AutoBackup(ref.read(databaseProvider), drive: DriveBackup(prompt: true));
  bool _local = false, _drive = false, _busy = false;
  int _days = 7;
  String? _email;
  DateTime? _lastLocal, _lastDrive;
  List<File> _files = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final local = await _auto.flag(AutoBackup.localKey);
    final drive = await _auto.flag(AutoBackup.driveKey);
    final days = await _auto.intervalDays();
    final ll = await _auto.last('local');
    final ld = await _auto.last('drive');
    final files = await _auto.localFiles();
    final stored = await _auto.driveEmail();
    final email = DriveBackup.configured && stored != null && stored.isNotEmpty
        ? stored
        : null;
    if (!mounted) return;
    setState(() {
      _local = local;
      _drive = drive;
      _days = days;
      _lastLocal = ll;
      _lastDrive = ld;
      _files = files;
      _email = email;
    });
  }

  void _say(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _guard(Future<void> Function() job) async {
    setState(() => _busy = true);
    try {
      await job();
    } catch (e) {
      _say('Failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
      await _load();
    }
  }

  Future<void> _signIn() => _guard(() async {
        final email = await _auto.drive.signIn();
        if (email != null) {
          await _auto.setDriveEmail(email);
          await _auto.setFlag(AutoBackup.driveKey, true);
        }
      });

  Future<void> _signOut() => _guard(() async {
        await _auto.drive.signOut();
        await _auto.setFlag(AutoBackup.driveKey, false);
        await _auto.setDriveEmail(null);
      });

  Future<void> _now({required bool local, required bool toDrive}) =>
      _guard(() async {
        final done = await _auto.runNow(local: local, toDrive: toDrive);
        _say('Backed up to ${done.join(' and ')}.');
      });

  Future<void> _restore(Future<List<int>> Function() read) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Replace all data?'),
        content: const Text(
            'Everything currently in FinBalance (all profiles, holdings and '
            'transactions) will be replaced by this backup. This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Replace')),
        ],
      ),
    );
    if (ok != true) return;
    await _guard(() async {
      try {
        final n = await BackupService(ref.read(databaseProvider))
            .restore(Uint8List.fromList(await read()));
        ref.invalidate(activeProfileIdProvider);
        ref.read(hasSelectedInitialProfileProvider.notifier).state = false;
        _say('Restored $n records.');
      } on FormatException catch (e) {
        _say(e.message);
      }
    });
  }

  Future<void> _restoreFromDrive() async {
    List<DriveBackupFile> files = const [];
    await _guard(() async => files = await _auto.drive.list());
    if (!mounted) return;
    if (files.isEmpty) return _say('No backups found in Google Drive.');
    final f = await showModalBottomSheet<DriveBackupFile>(
      context: context,
      builder: (c) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Text('Restore from Google Drive',
                style: AppTypography.titleMedium),
          ),
          for (final f in files)
            ListTile(
              title: Text(DateFormatter.formatDateTime(f.created)),
              subtitle: Text('${(f.size / 1024).ceil()} KB'),
              onTap: () => Navigator.pop(c, f),
            ),
        ]),
      ),
    );
    if (f != null) await _restore(() => _auto.drive.download(f.id));
  }

  String _when(DateTime? t) =>
      t == null ? 'Never' : DateFormatter.formatDateTime(t);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & restore')),
      body: ListView(
        padding: AppSpacing.scrollPadding(context),
        children: [
          if (_busy) const LinearProgressIndicator(),
          const SectionHeader(title: 'How often'),
          FinCard(
            child: DropdownButtonFormField<int>(
              initialValue:
                  AutoBackup.intervals.containsValue(_days) ? _days : 7,
              decoration: const InputDecoration(
                  labelText: 'Automatic backup interval',
                  helperText:
                      'Runs when the app is opened after this much time has passed.'),
              items: [
                for (final e in AutoBackup.intervals.entries)
                  DropdownMenuItem(value: e.value, child: Text(e.key)),
              ],
              onChanged: (v) async {
                if (v == null) return;
                await _auto.setIntervalDays(v);
                setState(() => _days = v);
              },
            ),
          ),
          const SectionHeader(title: 'Google Drive'),
          FinCard(
            child: !DriveBackup.configured
                ? const Text(
                    'Google Drive backup works in the Android app, once Google sign-in is set up in the build.')
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_email == null) ...[
                        const Text(
                            'Keep a copy in your own Google Drive, in a hidden folder only FinBalance can see.'),
                        const SizedBox(height: AppSpacing.sm),
                        FilledButton.icon(
                          icon: const Icon(Icons.login_rounded),
                          label: const Text('Sign in with Google'),
                          onPressed: _busy ? null : _signIn,
                        ),
                      ] else ...[
                        Text('Signed in as $_email'),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Automatic backup to Drive'),
                          subtitle: Text('Last backup: ${_when(_lastDrive)}'),
                          value: _drive,
                          onChanged: (v) async {
                            await _auto.setFlag(AutoBackup.driveKey, v);
                            setState(() => _drive = v);
                          },
                        ),
                        Wrap(spacing: AppSpacing.sm, children: [
                          FilledButton(
                              onPressed: _busy
                                  ? null
                                  : () => _now(local: false, toDrive: true),
                              child: const Text('Back up now')),
                          OutlinedButton(
                              onPressed: _busy ? null : _restoreFromDrive,
                              child: const Text('Restore')),
                          TextButton(
                              onPressed: _busy ? null : _signOut,
                              child: const Text('Sign out')),
                        ]),
                      ],
                    ],
                  ),
          ),
          const SectionHeader(title: 'This phone'),
          FinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Automatic backup on this phone'),
                  subtitle: Text('Last backup: ${_when(_lastLocal)}\n'
                      'Keeps the newest ${AutoBackup.keepLocal}. Removed if the app is uninstalled; use Drive or Export for a safe copy.'),
                  isThreeLine: true,
                  value: _local,
                  onChanged: (v) async {
                    await _auto.setFlag(AutoBackup.localKey, v);
                    setState(() => _local = v);
                  },
                ),
                FilledButton(
                    onPressed:
                        _busy ? null : () => _now(local: true, toDrive: false),
                    child: const Text('Back up now')),
                for (final f in _files)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(f.uri.pathSegments.last
                        .replaceFirst('finbalance_backup_', '')
                        .replaceFirst('.json', '')),
                    trailing: TextButton(
                        onPressed: _busy ? null : () => _restore(f.readAsBytes),
                        child: const Text('Restore')),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
