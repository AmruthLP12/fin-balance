import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/formatting/currency_formatter.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/fin_card.dart';
import '../../../core/widgets/status_badge.dart';

/// The summary at the top of an Assets category (mutual funds, stocks, PPF,
/// NPS, insurance...): invested, current value, overall and today's P&L, IRR.
/// Amounts show as 10K / 1.2L / 3Cr from ten thousand up; the button beside
/// the title switches them (and the Overview) to full amounts.
class CategorySummaryCard extends ConsumerWidget {
  const CategorySummaryCard({
    super.key,
    required this.title,
    required this.holdingsLabel,
    required this.investedPaise,
    required this.currentPaise,
    this.todayPaise,
    this.irr,
    this.lent = false,
    this.interestPaise = 0,
  });

  final String title;
  final String holdingsLabel;
  final int investedPaise;
  final int currentPaise;

  /// Today's change; null when none of these holdings has a daily price.
  final int? todayPaise;
  final double? irr;

  /// Money lent out: shows what was lent, what is outstanding and the
  /// interest recorded, instead of profit figures.
  final bool lent;
  final int interestPaise;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final full = ref.watch(fullAmountsProvider);
    String money(int p) => full
        ? CurrencyFormatter.formatPaise(p)
        : CurrencyFormatter.formatPaiseCompact(p);
    String signed(int p) => '${p >= 0 ? '+' : '-'}${money(p.abs())}';
    Color tone(num n) => n >= 0 ? AppColors.asset : AppColors.liability;

    final pnl = currentPaise - investedPaise;
    final pnlPct = investedPaise > 0 ? pnl * 100 / investedPaise : 0.0;
    final before = currentPaise - (todayPaise ?? 0);
    final todayPct =
        todayPaise != null && before > 0 ? todayPaise! * 100 / before : 0.0;

    Widget stat(String label, String value, {Color? color, String? sub}) =>
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: AppTypography.labelSmall
                      .copyWith(color: muted, fontSize: 12)),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value,
                    style: AppTypography.amountMedium
                        .copyWith(color: color, fontWeight: FontWeight.w700)),
              ),
              if (sub != null)
                Text(sub,
                    style: AppTypography.labelSmall
                        .copyWith(color: color, fontSize: 12)),
            ],
          ),
        );

    const gap = SizedBox(height: AppSpacing.md);
    return FinCard(
      backgroundColor:
          isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${title.toUpperCase()} SUMMARY',
                  style: AppTypography.labelSmall.copyWith(
                    color: muted,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              StatusBadge(label: holdingsLabel, type: BadgeType.neutral),
              IconButton(
                tooltip:
                    full ? 'Show in K / lakh / crore' : 'Show full amounts',
                visualDensity: VisualDensity.compact,
                iconSize: 20,
                icon: Icon(full
                    ? Icons.unfold_less_rounded
                    : Icons.unfold_more_rounded),
                onPressed: () =>
                    ref.read(fullAmountsProvider.notifier).state = !full,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (lent) ...[
            Row(children: [
              stat('Lent in total', money(investedPaise)),
              stat('Outstanding', money(currentPaise)),
            ]),
            gap,
            Row(children: [
              stat('Interest recorded', money(interestPaise),
                  color: AppColors.asset),
            ]),
          ] else ...[
            Row(children: [
              stat('Invested', money(investedPaise)),
              stat('Current value', money(currentPaise)),
            ]),
            gap,
            Row(children: [
              stat('Overall P&L', signed(pnl),
                  color: tone(pnl),
                  sub:
                      '${pnlPct >= 0 ? '+' : ''}${pnlPct.toStringAsFixed(1)}%'),
              stat(
                  "Today's P&L", todayPaise == null ? '—' : signed(todayPaise!),
                  color: todayPaise == null ? null : tone(todayPaise!),
                  sub: todayPaise == null
                      ? null
                      : '${todayPct >= 0 ? '+' : ''}${todayPct.toStringAsFixed(2)}%'),
            ]),
            gap,
            Row(children: [
              stat('Overall IRR',
                  irr == null ? '—' : '${irr!.toStringAsFixed(1)}%',
                  color: irr == null ? null : tone(irr!)),
              const Expanded(child: SizedBox.shrink()),
            ]),
          ],
        ],
      ),
    );
  }
}
