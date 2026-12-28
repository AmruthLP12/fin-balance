import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/assets/recurring_deposit_service.dart';
import '../../data/backup/auto_backup.dart';
import '../../features/nps/nps_providers.dart';
import 'database_provider.dart';
import 'nav_providers.dart';
import 'stock_providers.dart';

/// Human readable outcome of the last automatic NAV refresh (shown in Settings).
final navAutoRefreshStatusProvider = StateProvider<String?>((ref) => null);

/// Keeps NAVs fresh without the user pressing anything: checks when the app
/// opens, every time it returns to the foreground, and at the next due time
/// while it stays open. When offline it retries after a few minutes.
/// (Android does not let an idle app run at 3:00 AM, so "due" means the first
/// moment the app is next opened or resumed after 3:00 AM.)
class NavAutoRefresh extends ConsumerStatefulWidget {
  /// Tests turn this off so no timers or network calls are started.
  static bool enabled = true;

  const NavAutoRefresh({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<NavAutoRefresh> createState() => _NavAutoRefreshState();
}

class _NavAutoRefreshState extends ConsumerState<NavAutoRefresh>
    with WidgetsBindingObserver {
  static const _retryAfter = Duration(minutes: 10);
  Timer? _timer;
  Timer? _depositTimer;
  bool _running = false;
  bool _postingDeposits = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkDueDepositInstallments();
      _autoBackup();
      _check();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkDueDepositInstallments();
      _autoBackup();
      _check();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _depositTimer?.cancel();
    super.dispose();
  }

  Future<void> _autoBackup() async {
    if (!NavAutoRefresh.enabled) return;
    await AutoBackup(ref.read(databaseProvider)).runIfDue();
  }

  Future<void> _checkDueDepositInstallments() async {
    if (!NavAutoRefresh.enabled) return;
    _depositTimer?.cancel();
    if (_postingDeposits) return;
    _postingDeposits = true;
    try {
      final posted =
          await applyDueDepositTransactions(ref.read(databaseProvider));
      if (posted > 0) debugPrint('Auto-posted $posted RD installment(s).');
      final sips = await ref.read(sipsDaoProvider).recordAllDueInstallments(
          prepare: (code) => ref
              .read(navSyncServiceProvider)
              .getOrFetchSchemeDetails(code, includeHistoricalNav: true));
      if (sips > 0) {
        debugPrint('Auto-recorded $sips SIP installment(s).');
        ref.invalidate(activeProfileAssetsProvider);
        ref.invalidate(activeProfileTransactionsProvider);
      }
      final nps = await ref.read(npsServiceProvider).postDueMonthly();
      if (nps > 0) {
        debugPrint('Auto-added $nps monthly NPS/APY contribution(s).');
      }
    } catch (e) {
      debugPrint('Could not auto-post RD installments: $e');
    } finally {
      _postingDeposits = false;
      if (mounted) {
        final now = DateTime.now();
        final nextDay = DateTime(now.year, now.month, now.day + 1)
            .add(const Duration(seconds: 1));
        _depositTimer =
            Timer(nextDay.difference(now), _checkDueDepositInstallments);
      }
    }
  }

  Future<void> _check() async {
    if (!NavAutoRefresh.enabled || _running) return;
    _running = true;
    _timer?.cancel();
    final status = ref.read(navAutoRefreshStatusProvider.notifier);
    try {
      final settings = ref.read(appSettingsDaoProvider);
      final frequency =
          await settings.getSetting('nav_refresh_frequency') ?? 'daily';
      if (frequency == 'manual') return;
      final service = ref.read(navSyncServiceProvider);
      final summary = await service.syncAllPortfolioSchemes(
          force: false, frequency: frequency);
      try {
        final nps = ref.read(npsServiceProvider);
        // Same schedule and manual setting as the mutual fund refresh.
        if (await nps.hasAccounts() &&
            service.isSyncDue(await nps.lastRefresh(), frequency)) {
          await nps.refreshNavs();
        }
      } catch (e) {
        debugPrint('NPS NAV refresh failed: $e');
      }
      try {
        await ref.read(stockSyncServiceProvider).refresh();
      } catch (e) {
        debugPrint('Stock price refresh failed: $e');
      }
      final now = DateTime.now();
      if (summary.offline ||
          (summary.failedCount > 0 && summary.successCount == 0)) {
        status.state =
            'Auto-refresh failed at ${_hm(now)}: no internet connection or NAV service unreachable. Will retry.';
        _timer = Timer(_retryAfter, _check);
      } else {
        status.state = summary.failedCount > 0
            ? 'Auto-refresh at ${_hm(now)}: ${summary.successCount} updated, ${summary.failedCount} failed. Will retry.'
            : 'Auto-refresh checked at ${_hm(now)}.';
        final last = await service.getLastSuccessfulSyncTime();
        // Still holding yesterday's-or-older NAVs (e.g. Friday's not out yet on
        // Saturday morning)? Look again in a few hours, not tomorrow.
        final behind = summary.failedCount == 0 && await service.anyNavBehind();
        final next = summary.failedCount > 0
            ? now.add(_retryAfter)
            : behind
                ? now.add(const Duration(hours: 3, minutes: 1))
                : service.getNextEligibleSync(last, frequency)?.toLocal();
        if (next != null) {
          final wait = next.difference(now);
          _timer = Timer(
              wait.isNegative ? _retryAfter : wait + const Duration(seconds: 5),
              _check);
        }
      }
    } catch (e) {
      status.state = 'Auto-refresh error: $e';
      _timer = Timer(_retryAfter, _check);
    } finally {
      _running = false;
    }
  }

  static String _hm(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => widget.child;
}
