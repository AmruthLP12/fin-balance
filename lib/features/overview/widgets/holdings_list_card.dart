import 'package:flutter/material.dart';
import '../../../core/constants/asset_categories.dart';
import '../../../core/formatting/currency_formatter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/fin_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../database/app_database.dart';

/// Category breakdown of the profile's active assets and liabilities (either list can be hidden). Every category is listed, even when
/// empty, so gaps are visible. Rows are tappable and report their group value.
class HoldingsListCard extends StatelessWidget {
  final List<FinancialItem> assets;
  final List<FinancialItem> liabilities;
  final void Function(String groupValue, {required bool isLiability}) onTap;
  final bool showAssets;
  final bool showLiabilities;

  const HoldingsListCard({
    super.key,
    required this.assets,
    required this.liabilities,
    required this.onTap,
    this.showAssets = true,
    this.showLiabilities = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    int total(Iterable<FinancialItem> l) =>
        l.fold(0, (s, i) => s + i.currentValuationPaise);

    Widget row({
      required String title,
      required List<FinancialItem> items,
      required VoidCallback onTap,
      bool child = false,
    }) {
      return ListTile(
        dense: true,
        contentPadding: EdgeInsets.only(left: child ? 36 : 16, right: 16),
        visualDensity: child ? VisualDensity.compact : null,
        title: Text(title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: (child ? AppTypography.bodySmall : AppTypography.bodyMedium)
                .copyWith(
                    fontWeight: child ? FontWeight.w500 : FontWeight.w600)),
        subtitle: Text(
            items.isEmpty
                ? 'Nothing added yet'
                : '${items.length} ${items.length == 1 ? 'item' : 'items'}',
            style: AppTypography.labelSmall.copyWith(color: muted)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (items.isNotEmpty)
              Text(CurrencyFormatter.formatPaise(total(items)),
                  style: AppTypography.labelMedium
                      .copyWith(fontWeight: FontWeight.w700)),
            Icon(Icons.chevron_right_rounded, size: 18, color: muted),
          ],
        ),
        onTap: onTap,
      );
    }

    Widget section(String title, List<FinancialItem> items, Color color,
        bool isLiability, List<CategoryGroup> groups) {
      // Lent to Others and Other Assets share one overview row.
      final mergeFrom =
          isLiability ? -1 : groups.indexWhere((g) => g.value == 'money_lent');
      final merged = mergeFrom < 0
          ? <String>{}
          : groups.sublist(mergeFrom).map((g) => g.value).toSet();
      final shown = mergeFrom < 0
          ? groups
          : [...groups.sublist(0, mergeFrom), groups.last];
      final byGroup = <String, List<FinancialItem>>{};
      for (final i in items) {
        var key = groupOf(i.subType, groups).value;
        if (merged.contains(key)) key = groups.last.value;
        byGroup.putIfAbsent(key, () => []).add(i);
      }
      final rows = <Widget>[];
      for (final g in shown) {
        final groupItems = byGroup[g.value] ?? [];
        void open() => onTap(g.value, isLiability: isLiability);
        if (rows.isNotEmpty) rows.add(const Divider(height: 1));
        rows.add(row(title: g.label, items: groupItems, onTap: open));
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: title,
            badge: Text(CurrencyFormatter.formatPaise(total(items)),
                style: AppTypography.labelMedium
                    .copyWith(color: color, fontWeight: FontWeight.w700)),
          ),
          FinCard(padding: EdgeInsets.zero, child: Column(children: rows)),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showAssets)
          section('Assets', assets, AppColors.asset, false, assetGroups),
        if (showAssets && showLiabilities) const SizedBox(height: 16),
        if (showLiabilities)
          section('Liabilities', liabilities, AppColors.liability, true,
              liabilityGroups),
      ],
    );
  }
}
