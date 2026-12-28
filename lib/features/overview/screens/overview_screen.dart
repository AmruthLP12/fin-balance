import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/asset_categories.dart';
import '../../../core/formatting/currency_formatter.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/fin_card.dart';
import '../../../core/widgets/finbalance_logo.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../database/app_database.dart';
import '../../profile/widgets/profile_menu_button.dart';
import '../widgets/holdings_list_card.dart';
import '../widgets/portfolio_summary_card.dart';
import '../widgets/support_prompt_card.dart';

/// FinBalance Overview / Net Worth Dashboard dynamically scoped to active financial profile.
class OverviewScreen extends ConsumerStatefulWidget {
  const OverviewScreen({super.key});

  @override
  ConsumerState<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends ConsumerState<OverviewScreen> {
  bool get _fullAmounts => ref.watch(fullAmountsProvider);

  String _money(int paise) => _fullAmounts
      ? CurrencyFormatter.formatPaise(paise)
      : CurrencyFormatter.formatPaiseCompact(paise);

  int _touchedIndex = -1;
  int _selectedChartIndex =
      0; // 0: Portfolio (default), 1: Assets, 2: Liabilities

  static const List<Color> _chartPalette = [
    AppColors.brandPrimary,
    Color(0xFF10B981),
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
    Color(0xFFF59E0B),
    Color(0xFF06B6D4),
    Color(0xFFEC4899),
    Color(0xFF6366F1),
    Color(0xFF14B8A6),
    Color(0xFFE11D48),
  ];

  static const List<Color> _liabilityPalette = [
    Color(0xFFEF4444),
    Color(0xFFF97316),
    Color(0xFFEC4899),
    Color(0xFFB91C1C),
    Color(0xFFFB7185),
    Color(0xFFC2410C),
  ];

  Color _assetColor(int i) => _chartPalette[i % _chartPalette.length];
  Color _liabilityColor(int i) =>
      _liabilityPalette[i % _liabilityPalette.length];

  @override
  void initState() {
    super.initState();
    _loadSelectedChartPreference();
  }

  Future<void> _loadSelectedChartPreference() async {
    try {
      final db = ref.read(databaseProvider);
      final saved = await db.appSettingsDao.getSetting('dashboard_chart_tab');
      if (saved != null && mounted) {
        final parsed = int.tryParse(saved);
        if (parsed != null && parsed >= 0 && parsed <= 2) {
          setState(() => _selectedChartIndex = parsed);
        }
      }
    } catch (_) {
      // Default to 0 (Portfolio)
    }
  }

  Future<void> _onChartSelected(int index) async {
    setState(() {
      _selectedChartIndex = index;
      _touchedIndex = -1;
    });
    try {
      final db = ref.read(databaseProvider);
      await db.appSettingsDao
          .setSetting('dashboard_chart_tab', index.toString());
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final activeProfileAsync = ref.watch(activeProfileProvider);
    final assetsAsync = ref.watch(activeProfileAssetsProvider);
    final liabilitiesAsync = ref.watch(activeProfileLiabilitiesProvider);
    final transactionsAsync = ref.watch(activeProfileTransactionsProvider);
    final categoriesAsync = ref.watch(allCategoriesProvider);

    final profile = activeProfileAsync.value;
    final profileName = profile?.name ?? 'My Profile';

    final activeAssets = (assetsAsync.value ?? <FinancialItem>[])
        .where((a) => a.status == 'active' && !a.isTermInsurance)
        .toList();
    final activeLiabilities = (liabilitiesAsync.value ?? <FinancialItem>[])
        .where((a) => a.status == 'active')
        .toList();
    final transactions = transactionsAsync.value ?? <Transaction>[];
    final categoriesList = categoriesAsync.value ?? <FinancialCategory>[];
    final categoriesMap = {for (final c in categoriesList) c.id: c.name};

    final totalAssetsPaise = activeAssets.fold<int>(
      0,
      (sum, a) => sum + a.currentValuationPaise,
    );
    final totalLiabilitiesPaise = activeLiabilities.fold<int>(
      0,
      (sum, a) => sum + a.currentValuationPaise,
    );
    final netWorthPaise = totalAssetsPaise - totalLiabilitiesPaise;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Tooltip(
          message: 'Switch Family Profile',
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () {
              ref.read(hasSelectedInitialProfileProvider.notifier).state =
                  false;
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const FinBalanceLogo(
                    size: 28,
                    showText: true,
                    showTagline: false,
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.unfold_more_rounded,
                    size: 16,
                    color: isDark
                        ? AppColors.darkTextMuted
                        : AppColors.lightTextMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Support',
            icon: const Icon(Icons.favorite_border_rounded),
            onPressed: () => ref.read(mainTabProvider.notifier).state = 4,
          ),
          const ProfileMenuButton(radius: 16),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          const SupportPromptCard(),
          // Net Worth Hero Card
          FinCard(
            backgroundColor:
                isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '$profileName’s NET WORTH'.toUpperCase(),
                        style: AppTypography.labelSmall.copyWith(
                          color: isDark
                              ? AppColors.darkTextMuted
                              : AppColors.lightTextMuted,
                          letterSpacing: 1.0,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    const StatusBadge(
                      label: '100% Offline',
                      type: BadgeType.neutral,
                      icon: Icons.shield_outlined,
                    ),
                    IconButton(
                      tooltip: _fullAmounts
                          ? 'Show in K / lakh / crore'
                          : 'Show full amounts',
                      visualDensity: VisualDensity.compact,
                      iconSize: 20,
                      icon: Icon(_fullAmounts
                          ? Icons.unfold_less_rounded
                          : Icons.unfold_more_rounded),
                      onPressed: () => ref
                          .read(fullAmountsProvider.notifier)
                          .state = !_fullAmounts,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _money(netWorthPaise),
                  style: AppTypography.heroAmount.copyWith(
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.asset,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Total Assets',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _money(totalAssetsPaise),
                            style: AppTypography.amountMedium.copyWith(
                              color: AppColors.asset,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.liability,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Total Liabilities',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _money(totalLiabilitiesPaise),
                            style: AppTypography.amountMedium.copyWith(
                              color: AppColors.liability,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (activeAssets.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  const Divider(),
                  const SizedBox(height: AppSpacing.md),
                  PortfolioSummaryCard(
                    activeAssets: activeAssets,
                    transactions: transactions,
                    embedded: true,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Distribution & Analytics Section (Three switchable charts)
          _buildDistributionSection(
            context: context,
            isDark: isDark,
            activeAssets: activeAssets,
            activeLiabilities: activeLiabilities,
            categoriesMap: categoriesMap,
            totalAssetsPaise: totalAssetsPaise,
            totalLiabilitiesPaise: totalLiabilitiesPaise,
          ),
          const SizedBox(height: AppSpacing.lg),
          HoldingsListCard(
            assets: activeAssets,
            liabilities: activeLiabilities,
            // Portfolio shows both lists; Assets / Liabilities only their own.
            showAssets: _selectedChartIndex != 2,
            showLiabilities: _selectedChartIndex != 1,
            onTap: (groupValue, {required isLiability}) {
              if (isLiability) {
                ref.read(liabilitiesActiveCategoryProvider.notifier).state =
                    groupValue;
                ref.read(mainTabProvider.notifier).state = 2;
              } else {
                ref.read(assetsCategoryRequestProvider.notifier).state =
                    groupValue;
                ref.read(mainTabProvider.notifier).state = 1;
              }
            },
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  Widget _buildDistributionSection({
    required BuildContext context,
    required bool isDark,
    required List<FinancialItem> activeAssets,
    required List<FinancialItem> activeLiabilities,
    required Map<int, String> categoriesMap,
    required int totalAssetsPaise,
    required int totalLiabilitiesPaise,
  }) {
    final liabilityRows = _bySlice(activeLiabilities,
        groups: liabilityGroups, own: const {'loans'});
    final portfolioAssets = _byType(activeAssets);
    final portfolioLiabilities = _byType(activeLiabilities,
        groups: liabilityGroups, perType: const {'loans'});
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: 'Distribution & Analytics',
        ),
        const SizedBox(height: AppSpacing.xs),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : AppColors.lightBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (i, label) in const [
                  (0, 'Portfolio'),
                  (1, 'Assets'),
                  (2, 'Liabilities'),
                ])
                  _buildSegmentPill(
                    label: label,
                    isSelected: _selectedChartIndex == i,
                    isDark: isDark,
                    onTap: () => _onChartSelected(i),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (_selectedChartIndex == 0)
          _buildAllocationCard(
            isDark: isDark,
            title: 'Assets and Liabilities',
            emptyTitle: 'No Data Yet',
            entries: [...portfolioAssets, ...portfolioLiabilities],
            colors: [
              for (var i = 0; i < portfolioAssets.length; i++) _assetColor(i),
              for (var i = 0; i < portfolioLiabilities.length; i++)
                _liabilityColor(i),
            ],
            total: totalAssetsPaise + totalLiabilitiesPaise,
            showKey: true,
            centerLabel: 'Net worth',
            centerPaise: totalAssetsPaise - totalLiabilitiesPaise,
          )
        else if (_selectedChartIndex == 1)
          _buildAllocationCard(
            isDark: isDark,
            title: 'Assets',
            emptyTitle: 'No Assets Yet',
            entries: portfolioAssets,
            total: totalAssetsPaise,
            centerLabel: 'Assets',
            centerPaise: totalAssetsPaise,
          )
        else
          _buildAllocationCard(
            isDark: isDark,
            title: 'Liabilities',
            emptyTitle: 'No Liabilities',
            entries: liabilityRows,
            colors: [
              for (var i = 0; i < liabilityRows.length; i++) _liabilityColor(i)
            ],
            total: totalLiabilitiesPaise,
            centerLabel: 'Liabilities',
            centerPaise: totalLiabilitiesPaise,
          ),
      ],
    );
  }

  Widget _buildSegmentPill({
    required String label,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.brandPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 11,
            color: isSelected
                ? Colors.white
                : (isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
          ),
        ),
      ),
    );
  }

  static int _byName(MapEntry<String, int> a, MapEntry<String, int> b) =>
      a.key.toLowerCase().compareTo(b.key.toLowerCase());

  /// Items in the `own` groups get a slice each (named by what the user
  /// entered); every other group is one total slice.
  List<MapEntry<String, int>> _bySlice(List<FinancialItem> items,
      {List<CategoryGroup> groups = assetGroups,
      Set<String> own = const {'mutual_fund', 'stock', 'other_deposit'}}) {
    final rows = <MapEntry<String, int>>[];
    final totals = <String, int>{};
    for (final i in items) {
      final g = groupOf(i.subType, groups);
      if (own.contains(g.value)) {
        rows.add(MapEntry(i.name, i.currentValuationPaise));
      } else {
        totals[g.label] = (totals[g.label] ?? 0) + i.currentValuationPaise;
      }
    }
    return [...rows, ...totals.entries]
      ..sort(_byName);
  }

  /// Grouped view for the Portfolio chart: Mutual Funds and Stocks as one
  /// total each, deposits and loans one slice per type (FD, RD, Home Loan...),
  /// everything else one total per group (Other Assets, Other Borrowings).
  List<MapEntry<String, int>> _byType(List<FinancialItem> items,
      {List<CategoryGroup> groups = assetGroups,
      Set<String> perType = const {'other_deposit'}}) {
    final totals = <String, int>{};
    for (final i in items) {
      final g = groupOf(i.subType, groups);
      final label =
          perType.contains(g.value) && g.children.any((c) => c.$1 == i.subType)
              ? categoryLabel(i.subType)
              : g.label;
      totals[label] = (totals[label] ?? 0) + i.currentValuationPaise;
    }
    return totals.entries.toList()..sort(_byName);
  }

  /// Donut plus legend for a list of (label, amount) rows.
  Widget _buildAllocationCard({
    required bool isDark,
    required String title,
    required String emptyTitle,
    required List<MapEntry<String, int>> entries,
    required int total,
    required String centerLabel,
    required int centerPaise,
    List<Color>? colors,
    bool showKey = false,
  }) {
    if (entries.isEmpty || total <= 0) {
      return FinCard(
        child: EmptyStateView(
          icon: Icons.pie_chart_outline_rounded,
          title: emptyTitle,
          description: 'Nothing to chart yet.',
        ),
      );
    }
    Color color(int i) => colors?[i] ?? _assetColor(i);
    return FinCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: AppTypography.titleMedium
                  .copyWith(fontWeight: FontWeight.w700, fontSize: 14)),
          if (showKey)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(children: [
                for (final (c, t) in [
                  (_assetColor(0), 'Assets'),
                  (_liabilityColor(0), 'Liabilities'),
                ]) ...[
                  Icon(Icons.circle, size: 8, color: c),
                  const SizedBox(width: 4),
                  Text(t, style: AppTypography.labelSmall),
                  const SizedBox(width: 12),
                ],
              ]),
            ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 190,
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Soft shadow under the ring.
                      Container(
                        width: 148,
                        height: 148,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black
                                  .withValues(alpha: isDark ? 0.55 : 0.25),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                      ),
                      PieChart(
                        PieChartData(
                          pieTouchData: PieTouchData(
                            touchCallback: (event, response) {
                              final i = response
                                      ?.touchedSection?.touchedSectionIndex ??
                                  -1;
                              final next =
                                  event.isInterestedForInteractions ? i : -1;
                              if (next != _touchedIndex) {
                                setState(() => _touchedIndex = next);
                              }
                            },
                          ),
                          sections: [
                            for (var i = 0; i < entries.length; i++)
                              PieChartSectionData(
                                color: color(i),
                                value: entries[i].value.toDouble(),
                                title: entries[i].value / total >= 0.08
                                    ? '${(entries[i].value / total * 100).toStringAsFixed(0)}%'
                                    : '',
                                radius: i == _touchedIndex ? 42 : 34,
                                titleStyle: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white),
                              ),
                          ],
                          centerSpaceRadius: 40,
                          sectionsSpace: 2,
                        ),
                      ),
                      SizedBox(
                        width: 66,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(centerLabel,
                                style: AppTypography.labelSmall.copyWith(
                                    fontSize: 10,
                                    color: isDark
                                        ? AppColors.darkTextMuted
                                        : AppColors.lightTextMuted)),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(_money(centerPaise),
                                  style: AppTypography.bodyMedium
                                      .copyWith(fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  flex: 6,
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) => Row(
                      children: [
                        Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                                color: color(i), shape: BoxShape.circle)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(entries[i].key,
                              style: AppTypography.bodySmall.copyWith(
                                  fontWeight: FontWeight.w500, fontSize: 12),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                        ),
                        const SizedBox(width: 4),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(_money(entries[i].value),
                                style: AppTypography.bodySmall.copyWith(
                                    fontWeight: FontWeight.w600, fontSize: 12)),
                            Text(
                                '${(entries[i].value / total * 100).toStringAsFixed(1)}%',
                                style: AppTypography.labelSmall.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? AppColors.darkTextMuted
                                        : AppColors.lightTextMuted,
                                    fontSize: 10)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
