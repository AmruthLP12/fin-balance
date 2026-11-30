import '../../personal_debt/personal_debt_form.dart';
import '../../../data/loan/emi_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/providers/nav_bar_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/finbalance_logo.dart';
import '../../activity/screens/activity_screen.dart';
import '../../assets/screens/assets_screen.dart';
import '../../assets/screens/mutual_fund_search_screen.dart';
import '../../assets/deposit_add_actions.dart';
import '../../liabilities/screens/liabilities_screen.dart';
import '../../liabilities/widgets/add_liability_dialog.dart';
import '../../overview/screens/overview_screen.dart';
import '../../profile/widgets/profile_menu_button.dart';
import '../../settings/screens/settings_screen.dart';
import '../../settings/widgets/update_dialog.dart';

/// Responsive main navigation scaffold adapting cleanly between mobile, tablet, and desktop layouts.
///
/// Features:
/// - Handles Android back navigation: switches to Overview (tab 0) before returning to Profile Selection screen.
/// - Context-aware circular Floating Action Button (`+`) customized to primary investment workflows:
///   - Overview (0): Search and schedule mutual fund investments.
///   - Assets (1): Search and schedule mutual fund investments.
///   - Liabilities (2): Suppressed (planned for future milestone).
///   - Activity (3): Suppressed (manual transactions disabled in this milestone).
///   - Settings (4): Suppressed (null).
class MainScaffold extends ConsumerStatefulWidget {
  const MainScaffold({super.key});

  @override
  ConsumerState<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends ConsumerState<MainScaffold> {
  /// False while the bottom bar is slid away (scrolling down).
  bool _navVisible = true;

  void _setNavVisible(bool v) {
    if (_navVisible != v) setState(() => _navVisible = v);
  }

  /// Hide the bar when the user scrolls down, bring it back on any scroll up
  /// or at the top. (The user-scroll notification fires at the start of a drag,
  /// before there is any offset, so the updates are used instead.)
  bool _onScroll(ScrollNotification n) {
    if (n is! ScrollUpdateNotification ||
        n.metrics.axis != Axis.vertical ||
        !ref.read(autoHideNavBarProvider)) {
      return false;
    }
    final delta = n.scrollDelta ?? 0;
    if (delta > 0 && n.metrics.pixels > 56) {
      _setNavVisible(false);
    } else if (delta < 0 || n.metrics.pixels <= 0) {
      _setNavVisible(true);
    }
    return false;
  }

  int get _currentIndex => ref.read(mainTabProvider);
  set _currentIndex(int v) => ref.read(mainTabProvider.notifier).state = v;

  @override
  void initState() {
    super.initState();
    ref.read(databaseProvider).categoriesDao.repairHoldingCategories();
    applyDueEmis(ref.read(databaseProvider));
    // NAV refresh is handled app-wide by NavAutoRefresh.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) await checkForUpdates(context, ref, silent: true);
    });
  }

  static const List<Widget> _screens = <Widget>[
    OverviewScreen(),
    AssetsScreen(),
    LiabilitiesScreen(),
    ActivityScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    ref.watch(mainTabProvider);
    // A new tab always starts with the bar showing.
    ref.listen(mainTabProvider, (prev, next) => _setNavVisible(true));
    final showNav = _navVisible || !ref.watch(autoHideNavBarProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_currentIndex != 0) {
          _currentIndex = 0;
        } else {
          ref.read(hasSelectedInitialProfileProvider.notifier).state = false;
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 720;
          final isExpandedRail = constraints.maxWidth >= 1024;

          if (isWide) {
            // Desktop / Tablet layout with side NavigationRail
            return Scaffold(
              floatingActionButton: _buildContextualFab(context, isDark),
              body: Row(
                children: [
                  NavigationRail(
                    selectedIndex: _currentIndex,
                    extended: isExpandedRail,
                    minWidth: 72,
                    minExtendedWidth: 220,
                    backgroundColor: isDark
                        ? AppColors.darkSurfaceElevated
                        : AppColors.lightSurface,
                    leading: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                        horizontal: AppSpacing.sm,
                      ),
                      child: Tooltip(
                        message: 'Switch Family Profile',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            ref
                                .read(
                                    hasSelectedInitialProfileProvider.notifier)
                                .state = false;
                          },
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: FinBalanceLogo(
                              size: 32,
                              showText: isExpandedRail,
                              showTagline: false,
                            ),
                          ),
                        ),
                      ),
                    ),
                    trailing: const Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: EdgeInsets.only(bottom: AppSpacing.md),
                          child: ProfileMenuButton(radius: 18),
                        ),
                      ),
                    ),
                    onDestinationSelected: (index) {
                      _currentIndex = index;
                    },
                    destinations: const [
                      NavigationRailDestination(
                        icon: Icon(Icons.account_balance_wallet_outlined),
                        selectedIcon:
                            Icon(Icons.account_balance_wallet_rounded),
                        label: Text('Overview'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.trending_up_rounded),
                        selectedIcon: Icon(Icons.trending_up_rounded),
                        label: Text('Assets'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.credit_card_outlined),
                        selectedIcon: Icon(Icons.credit_card_rounded),
                        label: Text('Liabilities'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.receipt_long_outlined),
                        selectedIcon: Icon(Icons.receipt_long_rounded),
                        label: Text('Activity'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.tune_outlined),
                        selectedIcon: Icon(Icons.tune_rounded),
                        label: Text('Settings'),
                      ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1200),
                        child: IndexedStack(
                          index: _currentIndex,
                          children: _screens,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          // Mobile layout with bottom NavigationBar
          return Scaffold(
            floatingActionButton: _buildContextualFab(context, isDark),
            body: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: IndexedStack(
                index: _currentIndex,
                children: _screens,
              ),
            ),
            bottomNavigationBar: ClipRect(
                child: AnimatedAlign(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              heightFactor: showNav ? 1 : 0,
              child: NavigationBar(
                selectedIndex: _currentIndex,
                onDestinationSelected: (index) {
                  _currentIndex = index;
                },
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.account_balance_wallet_outlined),
                    selectedIcon: Icon(Icons.account_balance_wallet_rounded),
                    label: 'Overview',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.trending_up_rounded),
                    selectedIcon: Icon(Icons.trending_up_rounded),
                    label: 'Assets',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.credit_card_outlined),
                    selectedIcon: Icon(Icons.credit_card_rounded),
                    label: 'Liabilities',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.receipt_long_outlined),
                    selectedIcon: Icon(Icons.receipt_long_rounded),
                    label: 'Activity',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.tune_outlined),
                    selectedIcon: Icon(Icons.tune_rounded),
                    label: 'Settings',
                  ),
                ],
              ),
            )),
          );
        },
      ),
    );
  }

  /// Compact circular context-aware Floating Action Button
  Widget? _buildContextualFab(BuildContext context, bool isDark) {
    if (_currentIndex > 2) return null;
    if (_currentIndex == 2) {
      return FloatingActionButton(
        shape: const CircleBorder(),
        backgroundColor: AppColors.liability,
        foregroundColor: Colors.white,
        tooltip: ref.watch(liabilitiesActiveCategoryProvider) == 'loans'
            ? 'Add Loan'
            : 'Add Borrowing',
        onPressed: () => ref.read(liabilitiesActiveCategoryProvider) == 'loans'
            ? AddLiabilityDialog.show(context)
            : PersonalDebtForm.show(context, lent: false),
        child: const Icon(Icons.add_rounded, size: 28),
      );
    }
    // Only mutual funds can be added so far; other categories have no add flow.
    if (_currentIndex == 1) {
      final tab = ref.watch(assetsActiveCategoryProvider);
      if (tab == 'money_lent' || tab == 'other_asset') {
        return FloatingActionButton(
          shape: const CircleBorder(),
          backgroundColor: AppColors.asset,
          foregroundColor: Colors.white,
          tooltip: tab == 'other_asset' ? 'Add Asset' : 'Lend Money',
          onPressed: () => PersonalDebtForm.show(context, lent: true),
          child: const Icon(Icons.add_rounded, size: 28),
        );
      }
      if (tab == 'other_deposit') {
        final sub = ref.watch(assetsSubCategoryProvider);
        final add = depositAddFor(sub);
        if (add == null) return null;
        return FloatingActionButton(
          shape: const CircleBorder(),
          backgroundColor: AppColors.asset,
          foregroundColor: Colors.white,
          tooltip: add.label,
          onPressed: () => add.open(context),
          child: const Icon(Icons.add_rounded, size: 28),
        );
      }
      if (tab != 'mutual_fund' && tab != 'all') return null;
    }

    final String tooltip =
        _currentIndex == 0 ? 'Add Investment Schedule' : 'Add Asset';

    return FloatingActionButton(
      shape: const CircleBorder(),
      backgroundColor: AppColors.brandPrimary,
      foregroundColor: Colors.white,
      tooltip: tooltip,
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => const MutualFundSearchScreen(),
          ),
        );
      },
      child: const Icon(Icons.add_rounded, size: 28),
    );
  }
}
