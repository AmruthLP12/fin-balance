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
    final month =
        ref.watch(thisMonthTransactionsProvider).value ?? const <Transaction>[];
    final now = DateTime.now();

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

    final metrics = <(String, int)>[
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
    ];

    return FinCard(
      backgroundColor:
          isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurface,
      child: Wrap(
        spacing: AppSpacing.lg,
        runSpacing: AppSpacing.sm,
        children: [
          for (final (label, paise) in metrics)
            Column(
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
                    style: AppTypography.titleMedium
                        .copyWith(color: color, fontWeight: FontWeight.bold)),
              ],
            ),
        ],
      ),
    );
  }
}
