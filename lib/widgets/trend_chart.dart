import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../utils/app_theme.dart';
import '../utils/number_input.dart';

/// Values over time as one line. Time runs in reading direction, so from the
/// right in Arabic.
class TrendChart extends StatelessWidget {
  /// Oldest first, at least one.
  final List<(DateTime, double)> points;
  final Color color;
  final double? goal;
  final double? minY;
  final double? maxY;
  final double height;
  final String Function(double value)? format;

  const TrendChart({
    super.key,
    required this.points,
    this.color = AppColors.accent,
    this.goal,
    this.minY,
    this.maxY,
    this.height = 180,
    this.format,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final show = format ?? (v) => formatNumber(v, decimals: 1);
    double x(DateTime d) =>
        DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch /
        Duration.millisecondsPerDay *
        (rtl ? -1 : 1);
    DateTime date(double x) => DateTime.fromMillisecondsSinceEpoch(
      (x.abs() * Duration.millisecondsPerDay).round(),
      isUtc: true,
    );

    final values = [for (final (_, v) in points) v, ?goal];
    final low = minY ?? values.reduce(min);
    final high = maxY ?? values.reduce(max);
    // Room above and below, and never a flat line on the edge.
    final pad = minY != null && maxY != null ? 0.0 : max(1, (high - low) * .15);
    final bottom = (minY ?? low - pad).floorToDouble();
    final top = (maxY ?? high + pad).ceilToDouble();
    final spots = [for (final (d, v) in points) FlSpot(x(d), v)];
    if (rtl) spots.setAll(0, spots.reversed.toList());

    final step = max(1.0, ((top - bottom) / 3).ceilToDouble());
    const axis = TextStyle(
      fontSize: 15,
      color: AppColors.textTertiary,
      fontFeatures: tabularFigures,
    );
    final scale = AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 40,
        interval: step,
        minIncluded: false,
        maxIncluded: false,
        getTitlesWidget: (value, meta) => SideTitleWidget(
          meta: meta,
          child: Text(formatNumber(value), style: axis),
        ),
      ),
    );
    const hidden = AxisTitles();

    return Semantics(
      label:
          '${l.longDate(points.first.$1)}: ${show(points.first.$2)}. '
          '${l.longDate(points.last.$1)}: ${show(points.last.$2)}',
      excludeSemantics: true,
      child: Column(
        children: [
          SizedBox(
            height: height,
            child: LineChart(
              // Morphing between ranges pairs up unrelated days and tangles the line.
              duration: Duration.zero,
              LineChartData(
                minY: bottom,
                maxY: top,
                minX: spots.length == 1 ? spots.first.x - 1 : null,
                maxX: spots.length == 1 ? spots.first.x + 1 : null,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    preventCurveOverShooting: true,
                    curveSmoothness: 0.25,
                    color: color,
                    barWidth: 2,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      checkToShowDot: (spot, _) => spot.x == x(points.last.$1),
                      getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                        radius: 4,
                        color: color,
                        strokeWidth: 3,
                        strokeColor: AppColors.surface,
                      ),
                    ),
                  ),
                ],
                extraLinesData: ExtraLinesData(
                  horizontalLines: [
                    if (goal != null)
                      HorizontalLine(
                        y: goal!,
                        color: AppColors.textTertiary,
                        strokeWidth: 1,
                        dashArray: [4, 4],
                      ),
                  ],
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => AppColors.surfaceLight,
                    fitInsideHorizontally: true,
                    fitInsideVertically: true,
                    getTooltipItems: (touched) => [
                      for (final t in touched)
                        LineTooltipItem(
                          '${show(t.y)}\n',
                          const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                          children: [
                            TextSpan(
                              text: l.longDate(date(t.x)),
                              style: axis.copyWith(fontWeight: FontWeight.w400),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: rtl ? hidden : scale,
                  rightTitles: rtl ? scale : hidden,
                  topTitles: hidden,
                  bottomTitles: hidden,
                ),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: step,
                  getDrawingHorizontalLine: (_) =>
                      const FlLine(color: AppColors.border, strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 40),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l.longDate(points.first.$1), style: axis),
                if (points.length > 1)
                  Text(l.longDate(points.last.$1), style: axis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
