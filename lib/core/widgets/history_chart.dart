import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../formatting/currency_formatter.dart';
import '../formatting/date_formatter.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Line chart of a value over time, used by the fund and stock pages. It says
/// which dates are shown and how far back the data goes; dates carry the year.
class HistoryChart extends StatelessWidget {
  /// Oldest first, at least two.
  final List<({DateTime date, double value})> points;

  /// The oldest date there is data for, whatever range is shown.
  final DateTime dataFrom;

  final String Function(int index) tooltip;

  /// Opens the full-screen view; no button when null.
  final VoidCallback? onFullScreen;

  const HistoryChart({
    super.key,
    this.onFullScreen,
    required this.points,
    required this.dataFrom,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final small = AppTypography.labelSmall.copyWith(color: muted, fontSize: 10);

    final first = points.first, last = points.last;
    final lo = points.map((p) => p.value).reduce(math.min);
    final hi = points.map((p) => p.value).reduce(math.max);
    final spread = hi > lo ? hi - lo : math.max(hi * 0.1, 1.0);
    final decimals = spread < 10;
    String money(double v) => decimals
        ? CurrencyFormatter.format(v)
        : CurrencyFormatter.formatWhole(v);
    // Short ranges need the day; long ones read better by month.
    final axisDate = DateFormat(
        last.date.difference(first.date).inDays <= 120 ? 'd MMM' : 'MMM');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Expanded(
            child: Text(
              '${DateFormatter.formatDate(first.date)} – '
              '${DateFormatter.formatDate(last.date)}',
              style: AppTypography.titleMedium
                  .copyWith(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ),
          if (onFullScreen != null)
            IconButton(
              tooltip: 'Full screen',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.fullscreen_rounded),
              onPressed: onFullScreen,
            ),
        ]),
        const SizedBox(height: 2),
        Text('${money(first.value)} to ${money(last.value)}',
            style: AppTypography.bodySmall),
        Text('Data available from ${DateFormatter.formatDate(dataFrom)}',
            style: small),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 260,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: (points.length - 1).toDouble(),
              minY: math.max(0, lo - spread * 0.1),
              maxY: hi + spread * 0.1,
              gridData: FlGridData(
                drawVerticalLine: false,
                horizontalInterval: spread / 3,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: (isDark ? AppColors.darkBorder : AppColors.lightBorder)
                      .withValues(alpha: 0.5),
                  strokeWidth: 1,
                  dashArray: [4, 4],
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 60,
                    interval: spread / 3,
                    // The edge values would print on top of their neighbours.
                    minIncluded: false,
                    maxIncluded: false,
                    getTitlesWidget: (value, meta) => SideTitleWidget(
                      meta: meta,
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(money(value), style: small)),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 34,
                    interval: math.max(1, (points.length - 1) / 3),
                    getTitlesWidget: (value, meta) {
                      final i = value.round();
                      if (i < 0 || i >= points.length) return const SizedBox();
                      final date = points[i].date;
                      return SideTitleWidget(
                        meta: meta,
                        fitInside: SideTitleFitInsideData.fromTitleMeta(meta),
                        child: Text(
                          '${axisDate.format(date)}\n${date.year}',
                          textAlign: TextAlign.center,
                          style: small,
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  fitInsideHorizontally: true,
                  fitInsideVertically: true,
                  getTooltipItems: (touched) => [
                    for (final s in touched)
                      LineTooltipItem(
                        tooltip(s.x.round()),
                        const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 11),
                      ),
                  ],
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: [
                    for (var i = 0; i < points.length; i++)
                      FlSpot(i.toDouble(), points[i].value)
                  ],
                  isCurved: true,
                  curveSmoothness: 0.2,
                  preventCurveOverShooting: true,
                  color: AppColors.brandPrimary,
                  barWidth: 2.5,
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.brandPrimary.withValues(alpha: 0.25),
                        AppColors.brandPrimary.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
