import 'package:dio/dio.dart' show DioException;
import '../../nps/nps_import_screen.dart';
import '../../nps/nps_providers.dart';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../../core/providers/text_style_provider.dart';
import '../../../data/backup/backup_service.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../core/providers/nav_auto_refresh.dart';
import '../widgets/update_dialog.dart';
import '../../../core/widgets/open_link.dart';
import '../widgets/support_developer_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/formatting/date_formatter.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/providers/nav_providers.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/fin_card.dart';
import '../../../core/widgets/finbalance_logo.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/nav/models/nav_models.dart';
import '../../profile/screens/profile_management_screen.dart';
import '../../profile/widgets/profile_menu_button.dart';
import '../../vault/vault_screen.dart';
import 'backup_screen.dart';
import 'cas_import_screen.dart';
import 'privacy_policy_screen.dart';

/// Settings screen for managing application preferences, backup, and sync.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _isSyncing = false;
  PortfolioSyncSummary? _lastSyncSummary;
  String? _lastSyncError;
  String? _npsError;
  int _npsInfoKey = 0; // bumps to re-read the NPS last-updated time
  String? _version;
  String? _lastChecked;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((p) {
      if (mounted) setState(() => _version = p.version);
    }).catchError((_) {});
    ref.read(appSettingsDaoProvider).getSetting(updateLastCheckedKey).then((v) {
      if (mounted && v != null) setState(() => _lastChecked = v);
    });
  }

  void _say(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _exportBackup() async {
    try {
      final bytes = await BackupService(ref.read(databaseProvider)).export();
      final stamp = DateTime.now().toIso8601String().substring(0, 10);
      final saved = await FilePicker.saveFile(
        fileName: 'finbalance_backup_$stamp.json',
        bytes: bytes,
        mimeType: 'application/json',
      );
      if (saved != null) _say('Backup saved.');
    } catch (e) {
      _say('Backup failed: $e');
    }
  }

  Future<void> _importBackup() async {
    final picked = await FilePicker.pickFile(
        type: FileType.custom, allowedExtensions: ['json']);
    final path = picked?.path;
    if (path == null || !mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Replace all data?'),
        content: const Text(
            'Everything currently in FinBalance (all profiles, holdings and '
            'transactions) will be replaced by the backup. This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Replace')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final n = await BackupService(ref.read(databaseProvider))
          .restore(await File(path).readAsBytes());
      ref.invalidate(activeProfileIdProvider);
      ref.read(hasSelectedInitialProfileProvider.notifier).state = false;
      _say('Restored $n records.');
    } on FormatException catch (e) {
      _say(e.message);
    } catch (e) {
      _say('Restore failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final currentThemeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: Navigator.of(context).canPop(),
        title: Tooltip(
          message: 'Switch Family Profile',
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () {
              ref.read(hasSelectedInitialProfileProvider.notifier).state =
                  false;
            },
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child:
                  FinBalanceLogo(size: 28, showText: true, showTagline: false),
            ),
          ),
        ),
        actions: const [
          ProfileMenuButton(radius: 16),
          SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: ListView(
        padding: AppSpacing.scrollPadding(context, side: 16, bottom: 16),
        children: [
          const SectionHeader(title: 'Support the Developer'),
          const SupportDeveloperCard(),
          const SizedBox(height: AppSpacing.lg),

          // Privacy Banner
          FinCard(
            backgroundColor: isDark
                ? AppColors.brandPrimary.withValues(alpha: 0.1)
                : AppColors.brandPrimary.withValues(alpha: 0.05),
            borderColor: AppColors.brandPrimary.withValues(alpha: 0.3),
            child: Row(
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  color: AppColors.brandPrimaryLight,
                  size: 28,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '100% Local & Private',
                        style: AppTypography.titleMedium.copyWith(
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.lightTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'All investments, liabilities, and balances stay securely on your device. No cloud storage, no account logins.',
                        style: AppTypography.labelSmall.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Family Profiles
          const SectionHeader(title: 'Family Profiles'),
          FinCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.people_alt_outlined),
                  title: const Text('Manage Family Profiles',
                      style: AppTypography.titleMedium),
                  subtitle: const Text(
                    'Configure family members, switch profiles, set defaults',
                    style: AppTypography.bodyMedium,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ProfileManagementScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Preferences
          const SectionHeader(title: 'Preferences'),
          FinCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.brightness_6_outlined),
                  title: const Text('Theme Mode',
                      style: AppTypography.titleMedium),
                  subtitle: Text(
                    _themeModeTitle(currentThemeMode),
                    style: AppTypography.bodyMedium,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _showThemePicker,
                ),
                ListTile(
                  leading: const Icon(Icons.text_fields_rounded),
                  title: const Text('Font and text size',
                      style: AppTypography.titleMedium),
                  subtitle: Text(
                    '${ref.watch(textStyleProvider).font} · ${ref.watch(textStyleProvider).size}',
                    style: AppTypography.bodyMedium,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _showTextPicker,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // NAV & Synchronization
          const SectionHeader(title: 'Data Synchronization'),
          FinCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.sync_rounded),
                  title: const Text(
                    'NAV Refresh Policy',
                    style: AppTypography.titleMedium,
                  ),
                  subtitle: Text(
                    ref.watch(navRefreshFrequencyProvider) == 'daily'
                        ? 'Daily (3:00 AM)'
                        : ref.watch(navRefreshFrequencyProvider) == 'weekly'
                            ? 'Weekly (every 7 days)'
                            : 'Manual only (on demand)',
                    style: AppTypography.bodyMedium,
                  ),
                  trailing: StatusBadge(
                    label: ref.watch(navRefreshFrequencyProvider).toUpperCase(),
                    type: BadgeType.neutral,
                  ),
                  onTap: _showNavFrequencyPicker,
                ),
                const Divider(),
                FutureBuilder<DateTime?>(
                  future: ref
                      .read(navSyncServiceProvider)
                      .getLastSuccessfulSyncTime(),
                  builder: (context, snapshot) {
                    final lastSync = snapshot.data;
                    final frequency = ref.watch(navRefreshFrequencyProvider);
                    final nextEligible = ref
                        .read(navSyncServiceProvider)
                        .getNextEligibleSync(lastSync, frequency);

                    final lastSyncStr = lastSync != null
                        ? DateFormatter.formatDateTime(lastSync)
                        : 'Never';
                    final nextEligibleStr = frequency == 'manual'
                        ? 'Manual only'
                        : (nextEligible != null &&
                                nextEligible.isBefore(DateTime.now().toUtc()))
                            ? 'Due now'
                            : (nextEligible != null
                                ? DateFormatter.formatDateTime(nextEligible)
                                : 'Now');

                    return ListTile(
                      leading: const Icon(Icons.schedule_rounded),
                      title: const Text('Sync Schedule Status',
                          style: AppTypography.titleMedium),
                      subtitle: Text(
                        'Last sync: $lastSyncStr\nNext eligible: $nextEligibleStr'
                        '${ref.watch(navAutoRefreshStatusProvider) != null ? '\n${ref.watch(navAutoRefreshStatusProvider)}' : ''}',
                        style: AppTypography.labelSmall.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    );
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.refresh_rounded),
                  title: const Text('Manual NAV Sync',
                      style: AppTypography.titleMedium),
                  subtitle: const Text(
                      'Fetch latest published mutual fund values',
                      style: AppTypography.bodyMedium),
                  trailing: OutlinedButton(
                    onPressed: _isSyncing ? null : _runManualNavSync,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(80, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: _isSyncing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Sync Now'),
                  ),
                ),
                if (_lastSyncSummary != null) ...[
                  const Divider(),
                  ListTile(
                    leading: Icon(
                      _lastSyncSummary!.failedCount == 0
                          ? Icons.check_circle_outline_rounded
                          : Icons.warning_amber_rounded,
                      color: _lastSyncSummary!.failedCount == 0
                          ? AppColors.asset
                          : AppColors.warning,
                    ),
                    title: Text(
                      _lastSyncSummary!.failedCount == 0
                          ? 'Last Sync: All Schemes Updated'
                          : 'Last Sync: Partial Failure',
                      style: AppTypography.titleMedium,
                    ),
                    subtitle: Text(
                      'Success: ${_lastSyncSummary!.successCount} / ${_lastSyncSummary!.totalSchemes} schemes updated.${_lastSyncSummary!.failedCount > 0 ? " Failed: ${_lastSyncSummary!.failedCount}." : ""}',
                      style: AppTypography.bodyMedium,
                    ),
                  ),
                ],
                FutureBuilder<({bool has, DateTime? last})>(
                  key: ValueKey(_npsInfoKey),
                  future: () async {
                    final n = ref.read(npsServiceProvider);
                    return (
                      has: await n.hasAccounts(),
                      last: await n.lastRefresh()
                    );
                  }(),
                  builder: (context, snap) {
                    final d = snap.data;
                    if (d == null || !d.has) return const SizedBox.shrink();
                    final bad = _npsError != null;
                    return Column(children: [
                      const Divider(),
                      ListTile(
                        leading: Icon(
                          bad
                              ? Icons.warning_amber_rounded
                              : Icons.savings_outlined,
                          color: bad ? AppColors.warning : null,
                        ),
                        title: const Text('NPS NAVs',
                            style: AppTypography.titleMedium),
                        subtitle: Text(
                          'Last updated: ${d.last == null ? 'Never' : DateFormatter.formatDateTime(d.last!)}'
                          '${bad ? '\nSync Now could not update them: $_npsError' : ''}',
                          style: AppTypography.bodyMedium,
                        ),
                      ),
                    ]);
                  },
                ),
                if (_lastSyncError != null) ...[
                  const Divider(),
                  ListTile(
                    leading: const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.liability,
                    ),
                    title: const Text(
                      'Sync Error Details',
                      style: TextStyle(color: AppColors.liability),
                    ),
                    subtitle: Text(
                      _lastSyncError!,
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.liability,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Backup & Restore
          const SectionHeader(title: 'Backup & Restore'),
          FinCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.file_upload_outlined),
                  title: const Text('Export JSON Backup',
                      style: AppTypography.titleMedium),
                  subtitle: const Text(
                      'Save all profiles and data to a JSON file (not encrypted, keep it private)',
                      style: AppTypography.bodyMedium),
                  onTap: _exportBackup,
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.cloud_sync_outlined),
                  title: const Text('Automatic & Google Drive backup',
                      style: AppTypography.titleMedium),
                  subtitle: const Text(
                      'Back up on a schedule, restore from this phone or Drive',
                      style: AppTypography.bodyMedium),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                        builder: (_) => const BackupScreen()),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.file_download_outlined),
                  title: const Text('Import Backup',
                      style: AppTypography.titleMedium),
                  subtitle: const Text(
                      'Restore from a JSON backup (replaces current data)',
                      style: AppTypography.bodyMedium),
                  onTap: _importBackup,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          const SectionHeader(title: 'Security'),
          FinCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.key_outlined),
              title:
                  const Text('Saved logins', style: AppTypography.titleMedium),
              subtitle: const Text(
                  'Usernames and passwords, locked with fingerprint or PIN',
                  style: AppTypography.bodySmall),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const VaultScreen()),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          const SectionHeader(title: 'Import'),
          FinCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Import from CAS PDF',
                  style: AppTypography.titleMedium),
              subtitle: const Text(
                  'Mutual fund history from a CAMS + KFintech statement',
                  style: AppTypography.bodySmall),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                    builder: (_) => const CasImportScreen()),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          FinCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Import NPS statement (PDF)',
                  style: AppTypography.titleMedium),
              subtitle: const Text(
                  'Contributions into an NPS account you added',
                  style: AppTypography.bodySmall),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                    builder: (_) => const NpsImportScreen()),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Support Section
          const SectionHeader(title: 'Support'),
          FinCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.language_rounded),
                  title: const Text('Developer Portfolio',
                      style: AppTypography.titleMedium),
                  subtitle: const Text('https://amruthlp.vercel.app',
                      style: AppTypography.bodySmall),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => openLink(context, 'https://amruthlp.vercel.app'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.system_update_rounded),
                  title: const Text('Check for Updates',
                      style: AppTypography.titleMedium),
                  subtitle: Text(
                      _lastChecked == null
                          ? 'Never checked'
                          : 'Last checked ${_lastChecked!.substring(0, 16).replaceFirst('T', ' ')}',
                      style: AppTypography.bodySmall),
                  onTap: () async {
                    await checkForUpdates(context, ref);
                    final v = await ref
                        .read(appSettingsDaoProvider)
                        .getSetting(updateLastCheckedKey);
                    if (mounted) setState(() => _lastChecked = v);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy Policy',
                      style: AppTypography.titleMedium),
                  subtitle: const Text(
                      'Local-first privacy and zero-telemetry policy',
                      style: AppTypography.bodySmall),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const PrivacyPolicyScreen(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.contact_support_outlined),
                  title:
                      Text('Contact Details', style: AppTypography.titleMedium),
                  subtitle: Text('Contact details will be provided here.',
                      style: AppTypography.bodySmall),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // About Section
          const SectionHeader(title: 'About'),
          FinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const FinBalanceLogo(
                      size: 36,
                      showText: true,
                      showTagline: false,
                    ),
                    Text(
                      'v${_version ?? ''}',
                      style: AppTypography.labelSmall.copyWith(
                        color: isDark
                            ? AppColors.darkTextMuted
                            : AppColors.lightTextMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${AppConstants.appTagline}\nArchitected for local privacy, offline reliability, and comprehensive personal balance sheets.',
                  style: AppTypography.bodyMedium.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    const Icon(
                      Icons.code_rounded,
                      size: 20,
                      color: AppColors.brandPrimaryLight,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Built by Amruth L P',
                      style: AppTypography.titleMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.favorite_rounded,
                      size: 20,
                      color: AppColors.brandPrimaryLight,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Special thanks to Pradeep R for being a huge part of '
                        'making FinBalance what it is.',
                        style: AppTypography.bodyMedium.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  String _themeModeTitle(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return 'Follow System';
      case ThemeMode.light:
        return 'Light Theme';
      case ThemeMode.dark:
        return 'Dark Theme';
    }
  }

  void _showTextPicker() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusLg)),
      ),
      builder: (_) => Consumer(builder: (context, ref, _) {
        final cur = ref.watch(textStyleProvider);
        final notifier = ref.read(textStyleProvider.notifier);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Font', style: AppTypography.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Wrap(spacing: AppSpacing.sm, children: [
                  for (final f in fontChoices.keys)
                    ChoiceChip(
                      label: Text(f),
                      selected: cur.font == f,
                      onSelected: (_) => notifier.set(font: f),
                    ),
                ]),
                const SizedBox(height: AppSpacing.md),
                const Text('Text size', style: AppTypography.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Wrap(spacing: AppSpacing.sm, children: [
                  for (final z in sizeChoices.keys)
                    ChoiceChip(
                      label: Text(z),
                      selected: cur.size == z,
                      onSelected: (_) => notifier.set(size: z),
                    ),
                ]),
                const SizedBox(height: AppSpacing.md),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    icon: const Icon(Icons.restart_alt_rounded),
                    label: const Text('Reset to default'),
                    onPressed: cur.isDefault ? null : notifier.reset,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  void _showThemePicker() {
    final currentThemeMode = ref.read(themeModeProvider);
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusLg)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppSpacing.md),
              const Text('Choose Theme Mode', style: AppTypography.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              ListTile(
                leading: const Icon(Icons.brightness_auto_outlined),
                title: const Text('Follow System'),
                trailing: currentThemeMode == ThemeMode.system
                    ? const Icon(Icons.check)
                    : null,
                onTap: () {
                  ref
                      .read(themeModeProvider.notifier)
                      .setThemeMode(ThemeMode.system);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.light_mode_outlined),
                title: const Text('Light Theme'),
                trailing: currentThemeMode == ThemeMode.light
                    ? const Icon(Icons.check)
                    : null,
                onTap: () {
                  ref
                      .read(themeModeProvider.notifier)
                      .setThemeMode(ThemeMode.light);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.dark_mode_outlined),
                title: const Text('Dark Theme'),
                trailing: currentThemeMode == ThemeMode.dark
                    ? const Icon(Icons.check)
                    : null,
                onTap: () {
                  ref
                      .read(themeModeProvider.notifier)
                      .setThemeMode(ThemeMode.dark);
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        );
      },
    );
  }

  void _showNavFrequencyPicker() {
    final current = ref.read(navRefreshFrequencyProvider);
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusLg)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppSpacing.md),
              const Text('NAV Refresh Frequency',
                  style: AppTypography.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              ListTile(
                leading: const Icon(Icons.today_rounded),
                title: const Text('Daily (3:00 AM)'),
                subtitle: const Text(
                    'Default for active investors tracking daily market moves'),
                trailing: current == 'daily' ? const Icon(Icons.check) : null,
                onTap: () {
                  ref
                      .read(navRefreshFrequencyProvider.notifier)
                      .setFrequency('daily');
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.date_range_rounded),
                title: const Text('Weekly (7 Days)'),
                subtitle: const Text('Conserves battery and network bandwidth'),
                trailing: current == 'weekly' ? const Icon(Icons.check) : null,
                onTap: () {
                  ref
                      .read(navRefreshFrequencyProvider.notifier)
                      .setFrequency('weekly');
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.touch_app_rounded),
                title: const Text('Manual Only'),
                subtitle: const Text(
                    'Syncs only when explicitly requested via "Sync Now"'),
                trailing: current == 'manual' ? const Icon(Icons.check) : null,
                onTap: () {
                  ref
                      .read(navRefreshFrequencyProvider.notifier)
                      .setFrequency('manual');
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        );
      },
    );
  }

  Future<void> _runManualNavSync() async {
    setState(() {
      _isSyncing = true;
      _lastSyncError = null;
      _npsError = null;
    });
    PortfolioSyncSummary? summary;
    Object? mfError;
    try {
      summary =
          await ref.read(navSyncServiceProvider).syncAllPortfolioSchemes();
    } catch (e) {
      mfError = e;
    }
    // NPS NAVs are refreshed by the same button, even if the MF part failed.
    final nps = ref.read(npsServiceProvider);
    var npsDone = false;
    try {
      if (await nps.hasAccounts()) {
        await nps.refreshNavs();
        npsDone = true;
      }
    } catch (e) {
      _npsError = e is DioException ? 'no internet or NAV service down' : '$e';
    }
    if (!mounted) return;
    setState(() {
      _isSyncing = false;
      _npsInfoKey++;
      if (summary != null) _lastSyncSummary = summary;
      if (mfError != null) _lastSyncError = mfError.toString();
    });
    final ok = mfError == null &&
        _npsError == null &&
        (summary?.failedCount ?? 0) == 0;
    final mfText = mfError != null
        ? 'Unable to update mutual fund NAV.'
        : summary!.totalSchemes > 0
            ? 'Mutual fund NAV updated: ${summary.successCount} of ${summary.totalSchemes} schemes.'
            : 'No tracked schemes to sync in portfolio.';
    final npsText = npsDone
        ? ' NPS NAVs updated.'
        : _npsError != null
            ? ' NPS NAVs could not be updated.'
            : '';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(mfText + npsText),
      backgroundColor: ok ? AppColors.asset : AppColors.warning,
    ));
  }
}
