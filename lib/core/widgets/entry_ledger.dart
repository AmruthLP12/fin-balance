import 'package:flutter/material.dart';
import '../formatting/currency_formatter.dart';
import '../formatting/date_formatter.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// One row of an [EntryLedger].
class LedgerEntry {
  final DateTime date;
  final bool interest;
  final String title;
  final String? note;
  final int amountPaise;

  /// Optional trailing widget (an edit / delete menu).
  final Widget? menu;

  const LedgerEntry({
    required this.date,
    required this.interest,
    required this.title,
    required this.amountPaise,
    this.note,
    this.menu,
  });
}

/// Indian financial year (April to March) that [d] falls in, as its start year.
int financialYearOf(DateTime d) => d.month >= 4 ? d.year : d.year - 1;

String financialYearLabel(int start) =>
    'FY $start-${((start + 1) % 100).toString().padLeft(2, '0')}';

/// Money paid in and interest earned, in two columns, split by financial year,
/// with a Show filter and a year filter. Used by PPF, SSS, bonds, FD, RD, NSC.
class EntryLedger extends StatefulWidget {
  final String title;
  final List<LedgerEntry> entries;
  final String investedLabel;

  const EntryLedger({
    super.key,
    required this.entries,
    this.title = 'Transactions',
    this.investedLabel = 'Invested',
  });

  @override
  State<EntryLedger> createState() => _EntryLedgerState();
}

enum _Show { all, invested, interest }

class _EntryLedgerState extends State<EntryLedger> {
  _Show _show = _Show.all;
  int? _year; // null = all years

  static const _col = 84.0;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).brightness == Brightness.dark
        ? AppColors.darkTextMuted
        : AppColors.lightTextMuted;
    final years = {for (final e in widget.entries) financialYearOf(e.date)}
        .toList()
      ..sort((a, b) => b.compareTo(a));
    final year = years.contains(_year) ? _year : null;
    final shown = widget.entries
        .where((e) =>
            (year == null || financialYearOf(e.date) == year) &&
            (_show == _Show.all || (_show == _Show.interest) == e.interest))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final groups = <int, List<LedgerEntry>>{};
    for (final e in shown) {
      groups.putIfAbsent(financialYearOf(e.date), () => []).add(e);
    }
    int sum(Iterable<LedgerEntry> l) => l.fold(0, (s, e) => s + e.amountPaise);
    final twoCols = _show == _Show.all;

    Widget amountCell(int? paise, Color? color) => SizedBox(
          width: _col,
          child: paise == null
              ? null
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(CurrencyFormatter.formatPaise(paise),
                      style: AppTypography.titleMedium
                          .copyWith(color: color, fontWeight: FontWeight.w600)),
                ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
                child: Text(widget.title, style: AppTypography.titleMedium)),
            if (years.length > 1)
              DropdownButton<int?>(
                value: year,
                isDense: true,
                underline: const SizedBox.shrink(),
                onChanged: (v) => setState(() => _year = v),
                items: [
                  const DropdownMenuItem(value: null, child: Text('All years')),
                  for (final y in years)
                    DropdownMenuItem(
                        value: y,
                        child: Text(
                            '${financialYearLabel(y)} (${widget.entries.where((e) => financialYearOf(e.date) == y).length})')),
                ],
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        SegmentedButton<_Show>(
          showSelectedIcon: false,
          style: const ButtonStyle(visualDensity: VisualDensity.compact),
          segments: [
            const ButtonSegment(value: _Show.all, label: Text('All')),
            ButtonSegment(
                value: _Show.invested, label: Text(widget.investedLabel)),
            const ButtonSegment(value: _Show.interest, label: Text('Interest')),
          ],
          selected: {_show},
          onSelectionChanged: (v) => setState(() => _show = v.first),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (shown.isEmpty)
          const Text('Nothing recorded yet.')
        else
          for (final y in groups.keys.toList()
            ..sort((a, b) => b.compareTo(a))) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              color: muted.withValues(alpha: 0.12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                        '${financialYearLabel(y)} (${groups[y]!.length})',
                        style: AppTypography.labelMedium
                            .copyWith(fontWeight: FontWeight.bold)),
                  ),
                  if (twoCols) ...[
                    SizedBox(
                      width: _col,
                      child: Text(
                          CurrencyFormatter.formatPaise(
                              sum(groups[y]!.where((e) => !e.interest))),
                          textAlign: TextAlign.end,
                          style: AppTypography.labelSmall),
                    ),
                    SizedBox(
                      width: _col,
                      child: Text(
                          CurrencyFormatter.formatPaise(
                              sum(groups[y]!.where((e) => e.interest))),
                          textAlign: TextAlign.end,
                          style: AppTypography.labelSmall),
                    ),
                  ] else
                    Text(CurrencyFormatter.formatPaise(sum(groups[y]!)),
                        style: AppTypography.labelSmall),
                ],
              ),
            ),
            if (twoCols && y == groups.keys.reduce((a, b) => a > b ? a : b))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    const Spacer(),
                    SizedBox(
                        width: _col,
                        child: Text(widget.investedLabel,
                            textAlign: TextAlign.end,
                            style: AppTypography.labelSmall
                                .copyWith(color: muted))),
                    SizedBox(
                        width: _col,
                        child: Text('Interest',
                            textAlign: TextAlign.end,
                            style: AppTypography.labelSmall
                                .copyWith(color: muted))),
                  ],
                ),
              ),
            for (final e in groups[y]!)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.title, style: AppTypography.bodyMedium),
                          Text(
                              DateFormatter.formatDate(e.date) +
                                  ((e.note ?? '').isEmpty
                                      ? ''
                                      : ' · ${e.note}'),
                              style: AppTypography.labelSmall
                                  .copyWith(color: muted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                    if (twoCols) ...[
                      amountCell(e.interest ? null : e.amountPaise, null),
                      amountCell(
                          e.interest ? e.amountPaise : null, AppColors.asset),
                    ] else
                      amountCell(
                          e.amountPaise, e.interest ? AppColors.asset : null),
                    if (e.menu != null) e.menu!,
                  ],
                ),
              ),
          ],
      ],
    );
  }
}
