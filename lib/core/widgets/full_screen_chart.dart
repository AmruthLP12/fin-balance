import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../formatting/currency_formatter.dart';
import '../formatting/date_formatter.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// The price (NAV) line alone, full screen: pinch to zoom, drag to move,
/// tap or long-press to read a day, double tap to reset.
class FullScreenChart extends StatefulWidget {
  final String title;

  /// "NAV" or "Price".
  final String priceLabel;

  /// All the data, oldest first, at least two points.
  final List<({DateTime date, double value})> points;

  /// The user's average buy price per unit, when they hold any.
  final double? averageBuy;

  const FullScreenChart({
    super.key,
    required this.title,
    required this.priceLabel,
    required this.points,
    this.averageBuy,
  });

  @override
  State<FullScreenChart> createState() => _FullScreenChartState();
}

class _FullScreenChartState extends State<FullScreenChart> {
  static const _ranges = {
    '1M': 30,
    '3M': 91,
    '6M': 182,
    '1Y': 365,
    '3Y': 1095,
    '5Y': 1825,
    'ALL': 0,
  };
  static const _axisWidth = 64.0;

  String? _range = '1Y'; // null once zoomed or dragged
  bool _percent = false;
  bool _showAverage = true;
  bool _showMinMax = true;
  int? _picked;

  /// The part on screen, as positions in [FullScreenChart.points].
  late double _from, _to;
  late double _gestureFrom, _gestureSpan, _gestureFocal;

  double get _last => widget.points.length - 1.0;

  @override
  void initState() {
    super.initState();
    _showRange('1Y');
  }

  void _showRange(String range) {
    final days = _ranges[range]!;
    final cut = widget.points.last.date.subtract(Duration(days: days));
    var start =
        days == 0 ? 0 : widget.points.indexWhere((p) => !p.date.isBefore(cut));
    start = start.clamp(0, widget.points.length - 2);
    _range = range;
    _from = start.toDouble();
    _to = _last;
    _picked = null;
  }

  double _fraction(Offset local, double width) =>
      ((local.dx - _axisWidth) / math.max(1, width - _axisWidth))
          .clamp(0.0, 1.0);

  void _pick(Offset local, double width) =>
      setState(() => _picked = (_from + _fraction(local, width) * (_to - _from))
          .round()
          .clamp(0, widget.points.length - 1));

  void _zoomAndPan(ScaleUpdateDetails d, double width) {
    final span = (_gestureSpan / math.max(d.horizontalScale, 0.01))
        .clamp(math.min(5.0, _last), _last);
    // The day that was under the fingers stays under them.
    final anchor = _gestureFrom + _gestureFocal * _gestureSpan;
    final from = (anchor - _fraction(d.localFocalPoint, width) * span)
        .clamp(0.0, _last - span);
    setState(() {
      _from = from;
      _to = from + span;
      _range = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final small = AppTypography.labelSmall.copyWith(color: muted, fontSize: 10);

    final points = widget.points;
    final first = _from.round().clamp(0, points.length - 1);
    final end = _to.round().clamp(first, points.length - 1);
    final shown = points.sublist(first, end + 1);
    final base = shown.first.value;

    // What a price reads as in the chosen view: rupees, or % since the
    // first day on screen.
    double view(double price) =>
        _percent && base > 0 ? (price / base - 1) * 100 : price;
    String text(double v) => _percent
        ? '${v > 0 ? '+' : ''}${v.toStringAsFixed(2)}%'
        : CurrencyFormatter.format(v);

    final lowest = shown.map((p) => p.value).reduce(math.min);
    final highest = shown.map((p) => p.value).reduce(math.max);
    final mean = shown.fold<double>(0, (s, p) => s + p.value) / shown.length;
    final change = base > 0 ? (shown.last.value / base - 1) * 100 : 0.0;

    final average = _showAverage ? widget.averageBuy : null;
    final bounds = [
      view(lowest),
      view(highest),
      if (average != null) view(average),
    ];
    final lo = bounds.reduce(math.min), hi = bounds.reduce(math.max);
    final spread = hi > lo ? hi - lo : math.max(hi.abs() * 0.1, 1.0);

    final picked = _picked == null ? shown.last : points[_picked!];

    HorizontalLine line(double price, Color color, String label) =>
        HorizontalLine(
          y: view(price),
          color: color,
          strokeWidth: 1,
          dashArray: [6, 4],
          label: HorizontalLineLabel(
            show: true,
            alignment: Alignment.topRight,
            style: small.copyWith(color: color),
            labelResolver: (_) => '$label ${text(view(price))}',
          ),
        );

    Widget choice(String label, bool on, VoidCallback onTap) => ChoiceChip(
          label: Text(label, style: const TextStyle(fontSize: 11)),
          selected: on,
          showCheckmark: false,
          labelPadding: const EdgeInsets.symmetric(horizontal: 2),
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          onSelected: (_) => setState(onTap),
        );

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                IconButton(
                  tooltip: 'Exit full screen',
                  icon: const Icon(Icons.fullscreen_exit_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.title,
                          style: small,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      // The day picked, or the latest one on screen.
                      Text(
                        '${DateFormatter.formatDate(picked.date)}  |  '
                        '${CurrencyFormatter.format(picked.value)}'
                        '${_percent ? '  |  ${text(view(picked.value))}' : ''}',
                        style: AppTypography.bodyMedium
                            .copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ]),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onScaleStart: (d) {
                      _gestureFrom = _from;
                      _gestureSpan = _to - _from;
                      _gestureFocal =
                          _fraction(d.localFocalPoint, box.maxWidth);
                    },
                    onScaleUpdate: (d) => _zoomAndPan(d, box.maxWidth),
                    onTapUp: (d) => _pick(d.localPosition, box.maxWidth),
                    onLongPressStart: (d) =>
                        _pick(d.localPosition, box.maxWidth),
                    onLongPressMoveUpdate: (d) =>
                        _pick(d.localPosition, box.maxWidth),
                    onDoubleTap: () => setState(() => _showRange('1Y')),
                    child: LineChart(
                      duration: Duration.zero,
                      LineChartData(
                        minX: _from,
                        maxX: _to,
                        minY: lo - spread * 0.08,
                        maxY: hi + spread * 0.08,
                        clipData: const FlClipData.all(),
                        lineTouchData: const LineTouchData(enabled: false),
                        borderData: FlBorderData(show: false),
                        gridData: FlGridData(
                          drawVerticalLine: false,
                          horizontalInterval: spread / 4,
                          getDrawingHorizontalLine: (_) => FlLine(
                              color: muted.withValues(alpha: 0.15),
                              strokeWidth: 1),
                        ),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(),
                          rightTitles: const AxisTitles(),
                          // Dates are drawn under the chart, evenly spaced.
                          bottomTitles: const AxisTitles(),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: _axisWidth,
                              interval: spread / 4,
                              minIncluded: false,
                              maxIncluded: false,
                              getTitlesWidget: (v, meta) => SideTitleWidget(
                                meta: meta,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                      _percent
                                          ? '${v.toStringAsFixed(1)}%'
                                          : CurrencyFormatter.format(v),
                                      style: small),
                                ),
                              ),
                            ),
                          ),
                        ),
                        extraLinesData: ExtraLinesData(horizontalLines: [
                          if (_showMinMax) ...[
                            line(highest, AppColors.asset, 'High'),
                            line(lowest, AppColors.liability, 'Low'),
                          ],
                          if (average != null)
                            line(average, Colors.amber, 'My avg'),
                        ]),
                        showingTooltipIndicators: const [],
                        lineBarsData: [
                          LineChartBarData(
                            spots: [
                              // One point past each edge so the line reaches it.
                              for (var i = math.max(0, _from.floor());
                                  i <= math.min(points.length - 1, _to.ceil());
                                  i++)
                                FlSpot(i.toDouble(), view(points[i].value))
                            ],
                            color: AppColors.brandPrimary,
                            barWidth: 1.8,
                            dotData: FlDotData(
                              checkToShowDot: (spot, _) =>
                                  spot.x.round() == _picked,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: _axisWidth, top: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 0; i < 4; i++)
                      // Shrinks with large system fonts instead of overflowing.
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            DateFormatter.formatDate(points[
                                    (_from + (_to - _from) * i / 3)
                                        .round()
                                        .clamp(0, points.length - 1)]
                                .date),
                            style: small,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Return ${change > 0 ? '+' : ''}${change.toStringAsFixed(2)}%'
                '  ·  Low ${CurrencyFormatter.format(lowest)}'
                '  ·  Avg ${CurrencyFormatter.format(mean)}'
                '  ·  High ${CurrencyFormatter.format(highest)}',
                style: AppTypography.labelSmall,
              ),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                choice(widget.priceLabel, !_percent, () => _percent = false),
                choice('Returns %', _percent, () => _percent = true),
                choice('High / Low', _showMinMax,
                    () => _showMinMax = !_showMinMax),
                if (widget.averageBuy != null)
                  choice('My avg price', _showAverage,
                      () => _showAverage = !_showAverage),
              ]),
              const SizedBox(height: 6),
              Wrap(spacing: 4, runSpacing: 6, children: [
                for (final r in _ranges.keys)
                  choice(r, _range == r, () => _showRange(r)),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
