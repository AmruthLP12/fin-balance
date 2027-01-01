import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/calculations/financial_calculator.dart';
import '../../../core/formatting/currency_formatter.dart';
import '../../../core/formatting/date_formatter.dart';
import '../../../core/providers/daily_pnl.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/providers/nav_providers.dart';
import '../../../core/providers/stock_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/fin_card.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../database/app_database.dart';

/// Compact, elegant investment holding card designed to display essential performance
/// figures (Scheme Name, Invested, Current Value, IRR / P&L) without unnecessary clutter.
class HoldingCard extends ConsumerWidget {
  final FinancialItem item;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;

  const HoldingCard({
    super.key,
    required this.item,
    this.onDelete,
    this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final investedPaise = item.initialValuePaise;
    final currentValuationPaise = item.currentValuationPaise;
    final profitLossPaise = FinancialCalculator.calculateProfitLossPaise(
      investedPaise: investedPaise,
      currentValuationPaise: currentValuationPaise,
    );
    final isProfit = profitLossPaise >= 0;
    final units = item.unitCountMicroUnits; // ATP = invested / units held

    final absoluteReturn = FinancialCalculator.calculateAbsoluteReturn(
      investedPaise: investedPaise,
      currentValuationPaise: currentValuationPaise,
    );

    // Watch transactions for accurate dated XIRR
    final transactionsAsync = ref.watch(transactionsByItemProvider(
      (profileId: item.profileId, itemId: item.id),
    ));
    final transactions = transactionsAsync.value ?? [];

    final schemeCode =
        item.externalCode != null ? int.tryParse(item.externalCode!) : null;
    final schemeAsync = schemeCode != null
        ? ref.watch(schemeByCodeProvider(schemeCode))
        : const AsyncValue<MutualFundScheme?>.data(null);
    final scheme = schemeAsync.value;

    final xirr = FinancialCalculator.calculateHoldingXirr(
      transactions: transactions,
      currentValuationPaise: currentValuationPaise,
      valuationDate: scheme?.latestNavDate,
    );

    final today = ref.watch(dailyChangeByItemProvider).value?[item.id];
    final isStock = item.subType == 'stock';
    final exchange = isStock
        ? (ref.watch(stockExchangeProvider).value ??
            const {})[item.externalCode]
        : null;
    final price = isStock
        ? (ref.watch(latestStockPriceProvider).value ?? const {})[item.id]
        : null;
    final subtitle = isStock
        ? '${item.externalCode ?? ''}${exchange == null ? '' : ' · $exchange'} · ${item.unitCountMicroUnits ~/ 1000000} shares'
        : scheme?.fundHouse ?? _formatSubType(item.subType);
    final linkedSips =
        ref.watch(sipsByHoldingProvider(item.id)).value ?? const <SipPlan>[];
    final now = DateTime.now();
    final futureSip = linkedSips
        .where(
            (s) => s.startDate.isAfter(now) && item.currentValuationPaise == 0)
        .firstOrNull;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: FinCard(
        backgroundColor:
            isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurface,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Scheme Name & Return Badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: AppTypography.titleMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.lightTextPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: AppTypography.labelSmall.copyWith(
                            color: isDark
                                ? AppColors.darkTextMuted
                                : AppColors.lightTextMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                futureSip != null
                    ? const StatusBadge(
                        label: 'PLANNED',
                        type: BadgeType.scheduled,
                      )
                    : StatusBadge(
                        label:
                            '${isProfit ? '+' : ''}${item.subType == 'mutual_fund' || item.subType == 'stock' ? absoluteReturn.truncate() : absoluteReturn.toStringAsFixed(1)}%',
                        type: isProfit ? BadgeType.asset : BadgeType.liability,
                      ),
                if (onDelete != null)
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded, size: 18),
                    tooltip: 'Holding options',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onSelected: (val) {
                      if (val == 'delete' && onDelete != null) {
                        onDelete!();
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline_rounded,
                                color: AppColors.liability, size: 18),
                            SizedBox(width: 8),
                            Text('Remove Holding',
                                style: TextStyle(color: AppColors.liability)),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.sm),

            // The share's market price (latest close), with paise.
            if (price != null) ...[
              Text(
                'Price ${CurrencyFormatter.formatPaise(price.paise)}'
                '  ·  ${DateFormatter.formatDate(price.date)}',
                style: AppTypography.labelMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],

            // Compact metrics: Invested | Current Value | IRR / P&L. Funds and
            // stocks spell out overall P&L, today's P&L and IRR.
            if (item.subType == 'mutual_fund' || item.subType == 'stock') ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildCompactMetric(
                    label: 'INVESTED',
                    value: _down(investedPaise / 100),
                    isDark: isDark,
                  ),
                  _buildCompactMetric(
                    label: 'CURRENT VALUE',
                    value: _down(currentValuationPaise / 100),
                    valueColor: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary,
                    isDark: isDark,
                  ),
                  _buildCompactMetric(
                    label: 'ATP',
                    value:
                        units > 0 ? _down(investedPaise * 10000 / units) : '—',
                    isDark: isDark,
                    crossAxisAlignment: CrossAxisAlignment.end,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildCompactMetric(
                    label: 'OVERALL P&L',
                    value:
                        '${isProfit ? '+' : ''}${_down(profitLossPaise / 100)}',
                    valueColor:
                        isProfit ? AppColors.asset : AppColors.liability,
                    isDark: isDark,
                  ),
                  _buildCompactMetric(
                    label: "TODAY'S P&L",
                    value: today == null
                        ? '—'
                        : '${today.paise >= 0 ? '+' : ''}${_down(today.paise / 100)} (${today.pct.truncate()}%)',
                    valueColor: today == null
                        ? null
                        : (today.paise >= 0
                            ? AppColors.asset
                            : AppColors.liability),
                    isDark: isDark,
                    crossAxisAlignment: CrossAxisAlignment.center,
                  ),
                  _buildCompactMetric(
                    label: 'IRR',
                    value: xirr == null ? '—' : '${xirr.truncate()}%',
                    valueColor: xirr == null
                        ? null
                        : (xirr >= 0 ? AppColors.asset : AppColors.liability),
                    isDark: isDark,
                    crossAxisAlignment: CrossAxisAlignment.end,
                  ),
                ],
              ),
            ] else
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildCompactMetric(
                    label: 'INVESTED',
                    value: CurrencyFormatter.formatPaise(investedPaise),
                    isDark: isDark,
                  ),
                  _buildCompactMetric(
                    label: 'CURRENT VALUE',
                    value: CurrencyFormatter.formatPaise(currentValuationPaise),
                    valueColor: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary,
                    isDark: isDark,
                  ),
                  _buildCompactMetric(
                    label: xirr != null ? 'IRR' : 'PROFIT / LOSS',
                    value: xirr != null
                        ? '${xirr.toStringAsFixed(1)}%'
                        : '${isProfit ? '+' : ''}${CurrencyFormatter.formatPaise(profitLossPaise)}',
                    valueColor:
                        isProfit ? AppColors.asset : AppColors.liability,
                    isDark: isDark,
                    crossAxisAlignment: CrossAxisAlignment.end,
                  ),
                ],
              ),
            if (item.maturityDate != null &&
                _datedDeposits.contains(item.subType)) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Icon(Icons.event_rounded,
                      size: 14,
                      color: isDark
                          ? AppColors.darkTextMuted
                          : AppColors.lightTextMuted),
                  const SizedBox(width: 4),
                  Text(
                    'Matures ${DateFormatter.formatDate(item.maturityDate!)}'
                    '${_maturityIn(item.maturityDate!)}',
                    style: AppTypography.labelSmall.copyWith(
                      color: isDark
                          ? AppColors.darkTextMuted
                          : AppColors.lightTextMuted,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Whole rupees with the paise dropped, not rounded: 1736.90 → ₹1,736.
  static String _down(double rupees) =>
      CurrencyFormatter.formatWhole(rupees.truncate().toDouble());

  /// Deposits that run to a maturity date.
  static const _datedDeposits = {
    'fixed_deposit',
    'recurring_deposit',
    'ppf',
    'sss',
    'nsc',
    'bond',
    'insurance'
  };

  /// " · in 2y 3m" / " · in 12 days" / " · matured".
  static String _maturityIn(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final end = DateTime(date.year, date.month, date.day);
    if (end.isBefore(today)) return ' · matured';
    final days = end.difference(today).inDays;
    if (days < 60) return ' · in $days day${days == 1 ? '' : 's'}';
    final months = (end.year - today.year) * 12 + end.month - today.month;
    final y = months ~/ 12, m = months % 12;
    return ' · in ${y > 0 ? '${y}y ' : ''}${m}m';
  }

  Widget _buildCompactMetric({
    required String label,
    required String value,
    Color? valueColor,
    required bool isDark,
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.start,
  }) {
    // Shrinks a little instead of overflowing on narrow phones with big amounts.
    return Flexible(
        child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              crossAxisAlignment: crossAxisAlignment,
              children: [
                Text(
                  label,
                  style: AppTypography.labelSmall.copyWith(
                    color: isDark
                        ? AppColors.darkTextMuted
                        : AppColors.lightTextMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppTypography.labelMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: valueColor ??
                        (isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary),
                  ),
                ),
              ],
            )));
  }

  String _formatSubType(String subType) {
    switch (subType) {
      case 'mutual_fund':
        return 'Mutual Fund';
      case 'stock':
        return 'Stock';
      case 'fixed_deposit':
        return 'Fixed Deposit';
      case 'recurring_deposit':
        return 'Recurring Deposit';
      case 'nsc':
        return 'NSC';
      case 'gold':
        return 'Gold';
      case 'ppf':
        return 'PPF';
      case 'epf':
        return 'EPF';
      case 'gpf':
        return 'GPF';
      case 'nps':
        return 'NPS / APY';
      case 'bond':
        return 'Bond';
      case 'cash':
        return 'Cash & Bank';
      default:
        return 'Asset';
    }
  }
}
