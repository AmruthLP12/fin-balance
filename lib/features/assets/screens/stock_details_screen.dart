import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatting/currency_formatter.dart';
import '../../../core/formatting/date_formatter.dart';
import '../../../core/providers/daily_pnl.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/providers/stock_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/fin_card.dart';
import '../../../core/widgets/full_screen_chart.dart';
import '../../../core/widgets/history_chart.dart';
import '../../../data/stocks/stock_service.dart';
import '../../../database/app_database.dart';
import '../widgets/holding_overview_cards.dart';
import 'stock_dividend_screen.dart';
import 'stock_trade_screen.dart';

final _stockPricesProvider =
    StreamProvider.family<List<ValuationHistoryData>, int>((ref, id) => ref
        .watch(valuationsDaoProvider)
        .watchValuationHistory(id)
        .map((rows) => [...rows]
          ..sort((a, b) => b.valuationDate.compareTo(a.valuationDate))));

const _buyTypes = {'investment_purchase'};
const _sellTypes = {'redemption'};
const _dividendTypes = {'dividend_payout'};

/// One stock or ETF holding, laid out like a mutual fund's page: Overview,
/// Transactions and Performance History tabs.
class StockDetailsScreen extends ConsumerStatefulWidget {
  const StockDetailsScreen({super.key, required this.holding});
  final FinancialItem holding;

  @override
  ConsumerState<StockDetailsScreen> createState() => _StockDetailsScreenState();
}

class _StockDetailsScreenState extends ConsumerState<StockDetailsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  String _filter = 'ALL';
  String _range = '1Y';

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  FinancialItem get _item =>
      ref.read(financialItemByIdProvider(widget.holding.id)).value ??
      widget.holding;

  Future<void> _open({Transaction? edit}) => Navigator.of(context)
      .push<bool>(MaterialPageRoute(
          builder: (_) =>
              edit != null && _dividendTypes.contains(edit.transactionType)
                  ? StockDividendScreen(holding: _item, edit: edit)
                  : StockTradeScreen(
                      symbol: _item.externalCode ?? '',
                      name: _item.name,
                      holding: _item,
                      edit: edit)))
      .then((_) {});

  Future<void> _add() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.swap_vert_rounded),
            title: const Text('Buy or sell shares'),
            onTap: () => Navigator.pop(c, 'trade'),
          ),
          ListTile(
            leading: const Icon(Icons.payments_outlined),
            title: const Text('Add dividend'),
            onTap: () => Navigator.pop(c, 'dividend'),
          ),
        ]),
      ),
    );
    if (choice == 'trade') {
      await _open();
    } else if (choice == 'dividend' && mounted) {
      await Navigator.of(context).push<bool>(MaterialPageRoute(
          builder: (_) => StockDividendScreen(holding: _item)));
    }
  }

  Future<void> _delete(Transaction t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this trade?'),
        content: const Text(
            'The quantity and cost of the holding are adjusted back.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(transactionsDaoProvider).deleteInvestmentTransaction(t.id);
    }
  }

  Future<void> _deleteHolding(FinancialItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Remove Holding?'),
        content:
            Text('Remove "${item.name}" and all its trades from this profile?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          FilledButton(
              style:
                  FilledButton.styleFrom(backgroundColor: AppColors.liability),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Remove')),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(financialItemsDaoProvider).deleteHoldingCascade(item.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final item =
        ref.watch(financialItemByIdProvider(widget.holding.id)).value ??
            widget.holding;
    final txs = (ref
                .watch(transactionsByItemProvider(
                    (profileId: item.profileId, itemId: item.id)))
                .value ??
            const <Transaction>[])
        .where((t) =>
            _buyTypes.contains(t.transactionType) ||
            _sellTypes.contains(t.transactionType) ||
            _dividendTypes.contains(t.transactionType))
        .toList()
      ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    final prices = ref.watch(_stockPricesProvider(item.id)).value ?? const [];
    final latest = prices.isEmpty ? null : prices.first;
    final day = ref.watch(dailyChangeByItemProvider).value?[item.id];
    final profile = ref.watch(activeProfileProvider).value?.name ?? '—';

    return Scaffold(
      appBar: AppBar(
        title: Text(item.name, overflow: TextOverflow.ellipsis),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            tooltip: 'More actions',
            onSelected: (_) => _deleteHolding(item),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'delete',
                child: Row(children: [
                  Icon(Icons.delete_outline_rounded,
                      size: 20, color: AppColors.liability),
                  SizedBox(width: 8),
                  Text('Delete Holding',
                      style: TextStyle(color: AppColors.liability)),
                ]),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          labelColor:
              isDark ? AppColors.brandPrimaryLight : AppColors.brandPrimary,
          unselectedLabelColor:
              isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
          indicatorColor:
              isDark ? AppColors.brandPrimaryLight : AppColors.brandPrimary,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Transactions'),
            Tab(text: 'Performance'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add trade or dividend',
        onPressed: _add,
        child: const Icon(Icons.add_rounded),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _overview(item, txs, latest, day, profile, isDark),
          _transactions(txs, isDark),
          _performance(item, isDark),
        ],
      ),
    );
  }

  // ---- Overview ----

  /// The share's market price: the latest close and its change from the one
  /// before.
  Widget _priceCard(int priceMicro, DateTime date,
      ({int paise, double pct})? day, String? exchange, bool isDark) {
    final muted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    return FinCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              '${exchange == null ? '' : '$exchange '}price · close of ${DateFormatter.formatDate(date)}',
              style: AppTypography.labelSmall.copyWith(color: muted)),
          const SizedBox(height: 4),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            children: [
              Text(
                  CurrencyFormatter.formatPaise(
                      paiseFromPriceMicro(priceMicro)),
                  style: AppTypography.titleLarge
                      .copyWith(fontWeight: FontWeight.bold)),
              if (day != null)
                Text('${day.pct >= 0 ? '+' : ''}${day.pct.toStringAsFixed(2)}%',
                    style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: day.paise >= 0
                            ? AppColors.asset
                            : AppColors.liability)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _overview(
      FinancialItem item,
      List<Transaction> txs,
      ValuationHistoryData? latest,
      ({int paise, double pct})? day,
      String profile,
      bool isDark) {
    final price = latest?.unitPriceMicroPaise;
    Widget row(String label, String value, {Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label,
                  style: AppTypography.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextMuted
                          : AppColors.lightTextMuted)),
              const SizedBox(width: 16),
              Flexible(
                child: Text(value,
                    style: AppTypography.bodySmall
                        .copyWith(fontWeight: FontWeight.w600, color: color),
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        );
    final exchange = ref.watch(stockExchangeProvider).value?[item.externalCode];
    return SingleChildScrollView(
      padding: AppSpacing.scrollPadding(context, bottom: 88),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (price != null) ...[
                _priceCard(price, latest!.valuationDate, day, exchange, isDark),
                const SizedBox(height: AppSpacing.md),
              ],
              HoldingOverviewCards(
                holding: item,
                transactions: txs,
                unitName: 'Shares',
                decimals: 0,
                priceName: 'Price',
                valuationNote: latest == null
                    ? 'No price yet. It loads when you are online.'
                    : 'Valuation based on the close of ${DateFormatter.formatDate(latest.valuationDate)}',
              ),
              const SizedBox(height: AppSpacing.md),
              _dividendCard(item, txs, isDark),
              const SizedBox(height: AppSpacing.md),
              FinCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Investment Information',
                        style: AppTypography.titleMedium
                            .copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: AppSpacing.sm),
                    row('Name', item.name),
                    row('Symbol', item.externalCode ?? '—'),
                    row('Prices', '${exchange ?? 'NSE / BSE'} closing prices'),
                    row('Shares Held',
                        '${item.unitCountMicroUnits ~/ 1000000}'),
                    row(
                        'Latest Close',
                        price == null
                            ? '—'
                            : '${CurrencyFormatter.formatPaise((price / 10000).round())} (${DateFormatter.formatDate(latest!.valuationDate)})'),
                    row(
                        'Today',
                        day == null
                            ? '—'
                            : '${day.paise >= 0 ? '+' : ''}${CurrencyFormatter.formatPaise(day.paise)} (${day.pct.toStringAsFixed(2)}%)',
                        color: day == null
                            ? null
                            : (day.paise >= 0
                                ? AppColors.asset
                                : AppColors.liability)),
                    row(
                        'Investment Start Date',
                        item.startDate == null
                            ? '—'
                            : DateFormatter.formatDate(item.startDate!)),
                    row('Status', item.status.toUpperCase()),
                    row('Profile', profile),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Cash dividends, separate from the trades: what came in, and the yield.
  Widget _dividendCard(FinancialItem item, List<Transaction> txs, bool isDark) {
    final divs = txs
        .where((t) => _dividendTypes.contains(t.transactionType))
        .toList()
      ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    int net(Transaction t) => t.amountPaise - t.chargesPaise;
    final yearAgo = DateTime.now().subtract(const Duration(days: 365));
    final total = divs.fold<int>(0, (s, t) => s + net(t));
    final lastYear = divs
        .where((t) => t.transactionDate.isAfter(yearAgo))
        .fold<int>(0, (s, t) => s + net(t));
    String pct(int part, int whole) =>
        whole > 0 ? '${(part * 100 / whole).toStringAsFixed(2)}%' : '—';
    Widget metric(String label, String value) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: AppTypography.labelSmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextMuted
                        : AppColors.lightTextMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(value,
                style: AppTypography.titleMedium
                    .copyWith(fontWeight: FontWeight.bold)),
          ],
        );
    Widget pair(Widget a, Widget b) => Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: Row(children: [Expanded(child: a), Expanded(child: b)]),
        );
    return FinCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Dividends',
              style: AppTypography.titleMedium
                  .copyWith(fontWeight: FontWeight.bold)),
          if (divs.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.sm),
              child: Text('No dividends recorded. Use the + button to add one.',
                  style: AppTypography.labelSmall),
            )
          else ...[
            pair(
              metric('TOTAL RECEIVED', CurrencyFormatter.formatPaise(total)),
              metric('LAST 12 MONTHS', CurrencyFormatter.formatPaise(lastYear)),
            ),
            pair(
              metric(
                  'YIELD ON VALUE', pct(lastYear, item.currentValuationPaise)),
              metric('YIELD ON COST', pct(lastYear, item.initialValuePaise)),
            ),
            pair(
              metric('DIVIDENDS', '${divs.length}'),
              metric('LAST DIVIDEND',
                  '${CurrencyFormatter.formatPaise(net(divs.first))} · ${DateFormatter.formatDate(divs.first.transactionDate)}'),
            ),
          ],
        ],
      ),
    );
  }

  // ---- Transactions ----

  Widget _chip(String key, String label, bool isDark) {
    final selected = _filter == key;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        selected: selected,
        label: Text(label),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          color: selected
              ? Colors.white
              : (isDark
                  ? AppColors.darkTextPrimary
                  : AppColors.lightTextPrimary),
        ),
        backgroundColor:
            isDark ? AppColors.darkSurface : AppColors.lightBackground,
        selectedColor: AppColors.brandPrimary,
        checkmarkColor: Colors.white,
        onSelected: (_) => setState(() => _filter = key),
      ),
    );
  }

  Widget _transactions(List<Transaction> all, bool isDark) {
    final shown = all.where((t) {
      switch (_filter) {
        case 'PURCHASES':
          return _buyTypes.contains(t.transactionType);
        case 'SALES':
          return _sellTypes.contains(t.transactionType);
        case 'DIVIDENDS':
          return _dividendTypes.contains(t.transactionType);
      }
      return true;
    }).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text('Transactions (${shown.length})',
                style: AppTypography.titleMedium
                    .copyWith(fontWeight: FontWeight.bold)),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(children: [
            _chip('ALL', 'All (${all.length})', isDark),
            _chip('PURCHASES', 'Purchases', isDark),
            _chip('SALES', 'Sales', isDark),
            _chip('DIVIDENDS', 'Dividends', isDark),
          ]),
        ),
        const Divider(height: 1),
        Expanded(
          child: shown.isEmpty
              ? EmptyStateView(
                  icon: Icons.receipt_long_rounded,
                  title: 'No Matching Transactions',
                  description: _filter == 'ALL'
                      ? 'No trades recorded yet for this stock.'
                      : 'No trades found matching the selected filter.',
                )
              : ListView.builder(
                  padding: AppSpacing.scrollPadding(context, bottom: 88),
                  itemCount: shown.length,
                  itemBuilder: (_, i) => _txCard(shown[i], isDark),
                ),
        ),
      ],
    );
  }

  Widget _txCard(Transaction tx, bool isDark) {
    final dividend = _dividendTypes.contains(tx.transactionType);
    final sale = _sellTypes.contains(tx.transactionType) || dividend;
    final color = dividend
        ? AppColors.brandPrimary
        : (sale ? AppColors.asset : AppColors.liability);
    final muted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: FinCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                          sale
                              ? Icons.arrow_downward_rounded
                              : Icons.arrow_upward_rounded,
                          size: 16,
                          color: color),
                    ),
                    const SizedBox(width: 8),
                    Text(dividend ? 'Dividend' : (sale ? 'Sale' : 'Purchase'),
                        style: AppTypography.titleMedium
                            .copyWith(fontWeight: FontWeight.bold)),
                  ]),
                ),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(
                      '${sale ? '+' : '-'}${CurrencyFormatter.formatPaise(tx.amountPaise)}',
                      style: AppTypography.titleMedium
                          .copyWith(fontWeight: FontWeight.bold, color: color)),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.more_vert_rounded, size: 18),
                    onSelected: (a) =>
                        a == 'edit' ? _open(edit: tx) : _delete(tx),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                          value: 'edit', child: Text('Edit transaction')),
                      PopupMenuItem(
                          value: 'delete', child: Text('Delete transaction')),
                    ],
                  ),
                ]),
              ],
            ),
            const SizedBox(height: 6),
            const Divider(height: 1),
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(DateFormatter.formatDate(tx.transactionDate),
                    style: AppTypography.labelSmall.copyWith(color: muted)),
                if (!dividend || (tx.unitPriceMicroPaise ?? 0) > 0)
                  Text(
                      '${dividend ? 'Per share' : 'Price'}: ${CurrencyFormatter.formatPaise(((tx.unitPriceMicroPaise ?? 0) / 10000).round())}',
                      style: AppTypography.labelSmall),
                Text('Shares: ${(tx.unitsMicroUnits ?? 0) ~/ 1000000}',
                    style: AppTypography.labelSmall),
              ],
            ),
            if (tx.chargesPaise > 0) ...[
              const SizedBox(height: 4),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                      '${dividend ? 'Tax deducted' : 'Charges / Fees'}: ${CurrencyFormatter.formatPaise(tx.chargesPaise)}',
                      style: AppTypography.labelSmall
                          .copyWith(color: muted, fontSize: 11)),
                  if (tx.netAmountPaise != null)
                    Text(
                        'Net Cash: ${CurrencyFormatter.formatPaise(tx.netAmountPaise!)}',
                        style: AppTypography.labelSmall.copyWith(
                            fontWeight: FontWeight.w600, fontSize: 11)),
                ],
              ),
            ],
            if (tx.notes != null && tx.notes!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(tx.notes!,
                  style: AppTypography.bodySmall.copyWith(
                      fontStyle: FontStyle.italic, color: muted, fontSize: 11)),
            ],
          ],
        ),
      ),
    );
  }

  // ---- Performance History ----

  static const _ranges = {'1M': 30, '3M': 91, '6M': 182, '1Y': 365, 'ALL': 0};

  Widget _performance(FinancialItem item, bool isDark) {
    final symbol = item.externalCode ?? '';
    final history = ref.watch(stockHistoryProvider(symbol));
    return SingleChildScrollView(
      padding: AppSpacing.scrollPadding(context, bottom: 88),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: history.when(
            loading: () => const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator())),
            error: (_, __) => const EmptyStateView(
                icon: Icons.cloud_off_rounded,
                title: 'Could not load prices',
                description: 'Check your connection and open this page again.'),
            data: (closes) => closes.length < 2
                ? const EmptyStateView(
                    icon: Icons.show_chart_rounded,
                    title: 'No price history',
                    description:
                        'Price history comes from the price service, so it needs a connection.')
                : _performanceBody(item, closes, isDark),
          ),
        ),
      ),
    );
  }

  Widget _performanceBody(
      FinancialItem item, List<StockClose> closes, bool isDark) {
    final last = closes.last;
    final days = _ranges[_range]!;
    final from = days == 0 ? null : last.date.subtract(Duration(days: days));
    final shown = [
      for (final c in closes)
        if (from == null || !c.date.isBefore(from)) c
    ];
    final muted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    int? closeBefore(int daysAgo) {
      final cut = last.date.subtract(Duration(days: daysAgo));
      StockClose? best;
      for (final c in closes) {
        if (!c.date.isAfter(cut)) best = c;
      }
      return best?.closePaise;
    }

    const periods = [
      ('One week', 7),
      ('One month', 30),
      ('Three months', 91),
      ('Six months', 182),
      ('One year', 365),
      ('Three years', 1095),
      ('Five years', 1825),
    ];

    Widget cell(String t, {bool bold = false, Color? color}) => Expanded(
          child: Text(t,
              textAlign: TextAlign.end,
              style: AppTypography.bodySmall.copyWith(
                  fontWeight: bold ? FontWeight.w600 : null, color: color)),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: AppSpacing.xs,
          children: [
            Text('Closing Price Over Time',
                style: AppTypography.titleLarge
                    .copyWith(fontWeight: FontWeight.bold)),
            Container(
              decoration: BoxDecoration(
                color:
                    isDark ? AppColors.darkSurface : AppColors.lightBackground,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color:
                        isDark ? AppColors.darkBorder : AppColors.lightBorder),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (final r in _ranges.keys)
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => setState(() => _range = r),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _range == r
                            ? AppColors.brandPrimary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(r,
                          style: AppTypography.labelSmall.copyWith(
                              fontSize: 11,
                              fontWeight: _range == r
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: _range == r ? Colors.white : muted)),
                    ),
                  ),
              ]),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        FinCard(
          child: shown.length < 2
              ? const SizedBox(
                  height: 260,
                  child:
                      Center(child: Text('Not enough prices for this range')))
              : HistoryChart(
                  points: [
                    for (final c in shown)
                      (date: c.date, value: c.closePaise / 100)
                  ],
                  dataFrom: closes.first.date,
                  onFullScreen: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => FullScreenChart(
                        title: item.name,
                        priceLabel: 'Price',
                        points: [
                          for (final c in closes)
                            (date: c.date, value: c.closePaise / 100)
                        ],
                        averageBuy: item.unitCountMicroUnits > 0
                            ? item.initialValuePaise *
                                10000 /
                                item.unitCountMicroUnits
                            : null,
                      ),
                    ),
                  ),
                  tooltip: (i) =>
                      '${CurrencyFormatter.formatPaise(shown[i].closePaise)}\n'
                      '${DateFormatter.formatDate(shown[i].date)}',
                ),
        ),
        const SizedBox(height: AppSpacing.md),
        FinCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Trailing returns (%)',
                  style: AppTypography.titleMedium
                      .copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: AppSpacing.sm),
              Row(children: [
                Expanded(
                    flex: 2,
                    child: Text('Period',
                        style:
                            AppTypography.labelSmall.copyWith(color: muted))),
                cell('Absolute'),
                cell('Annualised'),
              ]),
              for (final (label, d) in periods)
                Builder(builder: (_) {
                  final then = closeBefore(d);
                  // A stock that did not exist that long ago has no figure.
                  final r = then == null || then <= 0
                      ? null
                      : (last.closePaise - then) / then;
                  final annual =
                      r == null ? null : math.pow(1 + r, 365 / d) - 1;
                  Color? tone(double? v) => v == null
                      ? null
                      : (v >= 0 ? AppColors.asset : AppColors.liability);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      Expanded(
                          flex: 2,
                          child: Text(label, style: AppTypography.bodySmall)),
                      cell(r == null ? '—' : (r * 100).toStringAsFixed(2),
                          bold: true, color: tone(r)),
                      cell(
                          annual == null
                              ? '—'
                              : (annual * 100).toStringAsFixed(2),
                          color: tone(annual?.toDouble())),
                    ]),
                  );
                }),
              const SizedBox(height: 4),
              Text(
                  'Closing prices, not adjusted for splits or bonuses, so returns across one can look wrong.',
                  style: AppTypography.labelSmall
                      .copyWith(color: muted, fontSize: 10)),
            ],
          ),
        ),
      ],
    );
  }
}
