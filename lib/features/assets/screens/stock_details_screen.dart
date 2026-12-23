import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/calculations/financial_calculator.dart';
import '../../../core/formatting/currency_formatter.dart';
import '../../../core/formatting/date_formatter.dart';
import '../../../core/providers/daily_pnl.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/fin_card.dart';
import '../../../database/app_database.dart';
import 'stock_trade_screen.dart';

final _stockPricesProvider =
    StreamProvider.family<List<ValuationHistoryData>, int>((ref, id) => ref
        .watch(valuationsDaoProvider)
        .watchValuationHistory(id)
        .map((rows) => [...rows]
          ..sort((a, b) => b.valuationDate.compareTo(a.valuationDate))));

const _typeLabels = {
  'investment_purchase': 'Bought',
  'redemption': 'Sold',
};

/// One stock or ETF holding: price, position, returns and its trades.
class StockDetailsScreen extends ConsumerWidget {
  const StockDetailsScreen({super.key, required this.holding});
  final FinancialItem holding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item =
        ref.watch(financialItemByIdProvider(holding.id)).value ?? holding;
    final symbol = item.externalCode ?? '';
    final txs = (ref
                .watch(transactionsByItemProvider(
                    (profileId: item.profileId, itemId: item.id)))
                .value ??
            const <Transaction>[])
        .where((t) => _typeLabels.containsKey(t.transactionType))
        .toList()
      ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    final prices = ref.watch(_stockPricesProvider(item.id)).value ?? const [];
    final latest = prices.isEmpty ? null : prices.first;
    final day = ref.watch(dailyChangeByItemProvider).value?[item.id];

    final shares = item.unitCountMicroUnits ~/ 1000000;
    final invested = item.initialValuePaise;
    final value = item.currentValuationPaise;
    final pnl = FinancialCalculator.calculateProfitLossPaise(
        investedPaise: invested, currentValuationPaise: value);
    final pnlPct = FinancialCalculator.calculateAbsoluteReturn(
        investedPaise: invested, currentValuationPaise: value);
    final xirr = FinancialCalculator.calculateHoldingXirr(
      transactions: txs,
      currentValuationPaise: value,
      valuationDate: latest?.valuationDate,
    );
    Color tone(num n) => n >= 0 ? AppColors.asset : AppColors.liability;
    String signed(int paise) =>
        '${paise >= 0 ? '+' : ''}${CurrencyFormatter.formatPaise(paise)}';

    Widget row(String label, String text, {Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: AppTypography.labelSmall),
              Text(text,
                  style: AppTypography.titleMedium.copyWith(
                      fontWeight: FontWeight.w600, color: color, fontSize: 14)),
            ],
          ),
        );

    Future<void> open({bool sell = false, Transaction? edit}) =>
        Navigator.of(context).push<bool>(MaterialPageRoute(
            builder: (_) => StockTradeScreen(
                symbol: symbol,
                name: item.name,
                holding: item,
                sell: sell,
                edit: edit)));

    return Scaffold(
      appBar: AppBar(title: Text(symbol)),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          FinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name,
                    style: AppTypography.titleMedium
                        .copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: AppSpacing.xs),
                if (latest?.unitPriceMicroPaise != null) ...[
                  Text(
                    CurrencyFormatter.formatPaise(
                        (latest!.unitPriceMicroPaise! / 10000).round()),
                    style: AppTypography.heroAmount.copyWith(fontSize: 22),
                  ),
                  Text(
                    'Close on ${DateFormatter.formatDate(latest.valuationDate)}'
                    '${day == null ? '' : '  ·  ${signed(day.paise)} (${day.pct.toStringAsFixed(2)}%) today'}',
                    style: AppTypography.labelSmall
                        .copyWith(color: day == null ? null : tone(day.paise)),
                  ),
                ] else
                  const Text('No price yet. It loads when you are online.',
                      style: AppTypography.labelSmall),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          FinCard(
            child: Column(
              children: [
                row('Quantity', '$shares'),
                row(
                    'Average price',
                    shares > 0
                        ? CurrencyFormatter.formatPaise(
                            (invested / shares).round())
                        : '—'),
                row('Invested', CurrencyFormatter.formatPaise(invested)),
                row('Current value', CurrencyFormatter.formatPaise(value)),
                row('Profit / loss',
                    '${signed(pnl)} (${pnlPct.toStringAsFixed(1)}%)',
                    color: tone(pnl)),
                row('IRR', xirr == null ? '—' : '${xirr.toStringAsFixed(1)}%',
                    color: xirr == null ? null : tone(xirr)),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => open(),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Buy'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: shares > 0 ? () => open(sell: true) : null,
                  icon: const Icon(Icons.remove_rounded),
                  label: const Text('Sell'),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Trades (${txs.length})', style: AppTypography.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          for (final t in txs)
            FinCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            '${_typeLabels[t.transactionType]} ${(t.unitsMicroUnits ?? 0) ~/ 1000000} × ${CurrencyFormatter.formatPaise(((t.unitPriceMicroPaise ?? 0) / 10000).round())}',
                            style: AppTypography.titleMedium
                                .copyWith(fontSize: 14)),
                        Text(
                            '${DateFormatter.formatDate(t.transactionDate)}'
                            '${t.chargesPaise > 0 ? '  ·  charges ${CurrencyFormatter.formatPaise(t.chargesPaise)}' : ''}',
                            style: AppTypography.labelSmall),
                      ],
                    ),
                  ),
                  Text(CurrencyFormatter.formatPaise(t.amountPaise),
                      style: AppTypography.titleMedium.copyWith(fontSize: 14)),
                  PopupMenuButton<String>(
                    onSelected: (v) async {
                      if (v == 'edit') {
                        await open(edit: t);
                      } else {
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
                          await ref
                              .read(transactionsDaoProvider)
                              .deleteInvestmentTransaction(t.id);
                        }
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}
