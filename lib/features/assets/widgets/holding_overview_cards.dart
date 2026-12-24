import 'package:flutter/material.dart';
import '../../../core/calculations/capital_gains.dart';
import '../../../core/calculations/financial_calculator.dart';
import '../../../core/formatting/currency_formatter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/fin_card.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../database/app_database.dart';
import '../../../database/precision/financial_precision.dart';

/// The top of a holding's Overview tab, the same for mutual funds and stocks:
/// the value card, then units in hand, units redeemed, and short and long
/// term capital gains (units held more than 365 days are long term).
class HoldingOverviewCards extends StatelessWidget {
  const HoldingOverviewCards({
    super.key,
    required this.holding,
    required this.transactions,
    this.unitName = 'Units',
    this.decimals = 4,
    this.priceName = 'NAV',
    this.valuationNote,
  });

  final FinancialItem? holding;
  final List<Transaction> transactions;

  /// "Units" for funds, "Shares" for stocks.
  final String unitName;
  final int decimals;
  final String priceName;
  final String? valuationNote;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final invested = holding?.initialValuePaise ?? 0;
    final value = holding?.currentValuationPaise ?? 0;
    final unitsMicro = holding?.unitCountMicroUnits ?? 0;
    final pnl = FinancialCalculator.calculateProfitLossPaise(
        investedPaise: invested, currentValuationPaise: value);
    final absReturn = FinancialCalculator.calculateAbsoluteReturn(
        investedPaise: invested, currentValuationPaise: value);
    final xirr = FinancialCalculator.calculateHoldingXirr(
        transactions: transactions, currentValuationPaise: value);
    final gains = computeCapitalGains(transactions, currentValuePaise: value);
    final isProfit = pnl >= 0;

    Color? tone(num n) =>
        n == 0 ? null : (n > 0 ? AppColors.asset : AppColors.liability);
    String signed(int p) =>
        '${p > 0 ? '+' : ''}${CurrencyFormatter.formatPaise(p)}';
    String units(int micro) =>
        FinancialPrecision.microUnitsToUnits(micro).toStringAsFixed(decimals);
    final avgPrice = unitsMicro > 0
        ? CurrencyFormatter.formatPaise(
            (invested * FinancialPrecision.microUnitsPerUnit / unitsMicro)
                .round())
        : '—';

    Widget metric(String label, String text, {Color? color}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color:
                    isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              text,
              style: AppTypography.titleMedium
                  .copyWith(fontWeight: FontWeight.bold, color: color),
            ),
          ],
        );

    Widget pair(Widget a, Widget b) => Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: Row(children: [Expanded(child: a), Expanded(child: b)]),
        );

    Widget title(String t) => Text(t,
        style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold));

    final muted = AppTypography.labelSmall.copyWith(
        color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
        fontSize: 10);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FinCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'CURRENT VALUATION',
                    style: AppTypography.labelSmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextMuted
                          : AppColors.lightTextMuted,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  StatusBadge(
                    label:
                        '${isProfit ? '+' : ''}${CurrencyFormatter.formatPaise(pnl)} (${absReturn.toStringAsFixed(2)}%)',
                    type: isProfit ? BadgeType.asset : BadgeType.liability,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                CurrencyFormatter.formatPaise(value),
                style: AppTypography.heroAmount.copyWith(
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.lightTextPrimary,
                ),
              ),
              if (valuationNote != null) ...[
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(Icons.info_outline_rounded,
                        size: 13,
                        color: isDark
                            ? AppColors.darkTextMuted
                            : AppColors.lightTextMuted),
                    const SizedBox(width: 4),
                    Expanded(child: Text(valuationNote!, style: muted)),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              const Divider(height: 1),
              pair(
                metric(
                    'TOTAL INVESTED', CurrencyFormatter.formatPaise(invested)),
                metric('PROFIT / LOSS', signed(pnl), color: tone(pnl)),
              ),
              pair(
                metric('ABSOLUTE RETURN',
                    '${absReturn >= 0 ? '+' : ''}${absReturn.toStringAsFixed(2)}%',
                    color: tone(absReturn)),
                metric(
                    'XIRR / IRR',
                    xirr != null
                        ? '${xirr >= 0 ? '+' : ''}${xirr.toStringAsFixed(2)}% p.a.'
                        : '—',
                    color: xirr == null ? null : tone(xirr)),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        FinCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title('$unitName in hand'),
              pair(
                metric('COST', CurrencyFormatter.formatPaise(invested)),
                metric('P&L', signed(pnl), color: tone(pnl)),
              ),
              pair(
                metric('VALUE', CurrencyFormatter.formatPaise(value)),
                metric(
                    'AVG. ${unitName == 'Units' ? 'NAV' : 'PRICE'}', avgPrice),
              ),
              pair(
                metric(unitName.toUpperCase(), units(unitsMicro)),
                metric(
                    '$unitName > 1 YR'.toUpperCase(), units(gains.longUnits)),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        FinCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title('$unitName redeemed'),
              if (gains.soldUnits == 0)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text('Nothing sold yet.', style: muted),
                )
              else ...[
                pair(
                  metric('COST',
                      CurrencyFormatter.formatPaise(gains.soldCostPaise)),
                  metric('P&L', signed(gains.realisedPaise),
                      color: tone(gains.realisedPaise)),
                ),
                pair(
                  metric('PROCEEDS',
                      CurrencyFormatter.formatPaise(gains.soldProceedsPaise)),
                  metric(unitName.toUpperCase(), units(gains.soldUnits)),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        FinCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title('Capital gains'),
              const SizedBox(height: 2),
              Text(
                  'Short term: held 365 days or less. Long term: held more than 365 days. Oldest $unitName are sold first.',
                  style: muted),
              pair(
                metric('SHORT TERM · HELD', units(gains.shortUnits)),
                metric('LONG TERM · HELD', units(gains.longUnits)),
              ),
              pair(
                metric('SHORT TERM · UNREALISED',
                    signed(gains.shortUnrealisedPaise),
                    color: tone(gains.shortUnrealisedPaise)),
                metric(
                    'LONG TERM · UNREALISED', signed(gains.longUnrealisedPaise),
                    color: tone(gains.longUnrealisedPaise)),
              ),
              pair(
                metric(
                    'SHORT TERM · REALISED', signed(gains.shortRealisedPaise),
                    color: tone(gains.shortRealisedPaise)),
                metric('LONG TERM · REALISED', signed(gains.longRealisedPaise),
                    color: tone(gains.longRealisedPaise)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
