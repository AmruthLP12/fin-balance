import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/formatting/currency_formatter.dart';
import '../../core/providers/database_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/fin_card.dart';
import '../../database/app_database.dart';
import 'personal_debt_details_screen.dart' show personalMonthlyInterest;

enum FlowKind { lent, borrowed, loans }

/// Status card at the top of Lent to Others, Other Borrowings and Loans:
/// interest received / paid per month on what is still outstanding, and how
/// much was lent / borrowed / taken this calendar month.
class FlowStatusCard extends ConsumerWidget {
  final FlowKind kind;

  /// The page's items (any status); only ongoing ones count towards interest.
  final List<FinancialItem> items;

  const FlowStatusCard({super.key, required this.kind, required this.items});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final color = kind == FlowKind.lent ? AppColors.asset : AppColors.liability;
    final all = ref.watch(allProfileTransactionsProvider).value ??
        const <Transaction>[];
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final nextMonth = DateTime(now.year, now.month + 1, 1);
    // Only this calendar month: an entry dated in a later month is not "this month".
    final month = all.where((t) =>
        !t.transactionDate.isBefore(monthStart) &&
        t.transactionDate.isBefore(nextMonth));

    final ongoing = items
        .where((i) => i.status == 'active' && i.currentValuationPaise > 0)
        .toList();
    final interest =
        ongoing.fold<int>(0, (s, i) => s + (personalMonthlyInterest(i) ?? 0));
    final emi = ongoing.fold<int>(0, (s, i) => s + (i.emiPaise ?? 0));
    final itemIds = {for (final i in items) i.id};
    // Money that moved this month: lent / borrowed entries, or loans started this month.
    final thisMonth = kind == FlowKind.loans
        ? items
            .where((i) =>
                i.startDate != null &&
                i.startDate!.year == now.year &&
                i.startDate!.month == now.month)
            .fold<int>(0, (s, i) => s + i.initialValuePaise)
        : month
            .where((t) =>
                t.financialItemId != null &&
                itemIds.contains(t.financialItemId) &&
                t.transactionType ==
                    (kind == FlowKind.lent
                        ? 'lend_given'
                        : 'borrowing_received'))
            .fold<int>(0, (s, t) => s + t.amountPaise);

    final interestType =
        kind == FlowKind.lent ? 'interest_received' : 'interest_paid';
    final interestTx = all.where((t) =>
        t.financialItemId != null &&
        itemIds.contains(t.financialItemId) &&
        t.transactionType == interestType);
    final interestMonth = interestTx
        .where((t) =>
            !t.transactionDate.isBefore(monthStart) &&
            t.transactionDate.isBefore(nextMonth))
        .fold<int>(0, (s, t) => s + t.amountPaise);
    final interestAll = interestTx.fold<int>(0, (s, t) => s + t.amountPaise);

    // Borrowings: the whole picture first (what is still owed, all borrowed, all repaid).
    final repaid = all
        .where((t) =>
            t.financialItemId != null &&
            itemIds.contains(t.financialItemId) &&
            t.transactionType == 'debt_repayment')
        .fold<int>(0, (s, t) => s + t.amountPaise);
    final remaining =
        ongoing.fold<int>(0, (s, i) => s + i.currentValuationPaise);
    final borrowedTotal = items.fold<int>(0, (s, i) => s + i.initialValuePaise);

    final metrics = <(String, int)>[
      if (kind == FlowKind.borrowed) ...[
        ('Ongoing borrowing (${ongoing.length})', remaining),
        ('Borrowed till now', borrowedTotal),
        ('Repaid till now', repaid),
      ],
      (
        kind == FlowKind.lent
            ? 'Interest receiving / month'
            : 'Interest paying / month',
        interest
      ),
      if (kind == FlowKind.loans) ('EMI total / month', emi),
      (
        switch (kind) {
          FlowKind.lent => 'Lent this month',
          FlowKind.borrowed => 'Borrowed this month',
          FlowKind.loans => 'Loans taken this month',
        },
        thisMonth
      ),
      if (kind != FlowKind.loans) ...[
        (
          kind == FlowKind.lent
              ? 'Interest earned this month'
              : 'Interest paid this month',
          interestMonth
        ),
        (
          kind == FlowKind.lent
              ? 'Interest earned overall'
              : 'Interest paid overall',
          interestAll
        ),
      ],
    ];

    return FinCard(
      backgroundColor:
          isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurface,
      child: LayoutBuilder(
        builder: (context, box) => Wrap(
          spacing: AppSpacing.lg,
          runSpacing: AppSpacing.md,
          children: [
            for (final (label, paise) in metrics)
              SizedBox(
                width: (box.maxWidth - AppSpacing.lg) / 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label.toUpperCase(),
                        style: AppTypography.labelSmall.copyWith(
                            color: muted,
                            fontSize: 9,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(CurrencyFormatter.formatPaise(paise),
                        style: AppTypography.titleMedium.copyWith(
                            color: color, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
