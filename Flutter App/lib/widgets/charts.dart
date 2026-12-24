import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// One labelled value on a chart (x axis label + y value).
class ChartPoint {
  const ChartPoint(this.label, this.value);

  final String label;
  final double value;
}

/// Line chart for a trend across sessions. Points with no value are skipped
/// by the caller, so the chart only shows real recorded data.
class TrendLineChart extends StatelessWidget {
  const TrendLineChart({super.key, required this.points, this.color = AppColors.green, this.unit = '', this.fixedMin, this.fixedMax, this.height = 200});

  final List<ChartPoint> points;
  final Color color;
  final String unit;
  final double? fixedMin;
  final double? fixedMax;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return SizedBox(
        height: 80,
        child: Center(child: Text(points.isEmpty ? 'No data recorded yet' : 'At least 2 sessions are needed to show a trend')),
      );
    }
    final values = points.map((p) => p.value).toList();
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    final pad = math.max(2.0, (high - low) * 0.2);
    final minY = fixedMin ?? (low - pad).floorToDouble();
    final maxY = fixedMax ?? (high + pad).ceilToDouble();
    final step = points.length > 6 ? (points.length / 5).ceil() : 1;

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minY: minY,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.border, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, meta) => Text(value.toStringAsFixed(0), style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                reservedSize: 26,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (value != i.toDouble() || i < 0 || i >= points.length || i % step != 0) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(points[i].label, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) => spots
                  .map((s) => LineTooltipItem(
                        '${points[s.x.toInt()].label}\n${s.y.toStringAsFixed(1)}$unit',
                        const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
                      ))
                  .toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), points[i].value)],
              isCurved: true,
              preventCurveOverShooting: true,
              color: color,
              barWidth: 3,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.15)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Simple vertical bar chart (counts, per-delivery values, comparisons).
class SimpleBarChart extends StatelessWidget {
  const SimpleBarChart({super.key, required this.points, this.color = AppColors.green, this.secondPoints, this.secondColor = AppColors.textMuted, this.height = 200, this.maxY, this.rotateLabels = false});

  final List<ChartPoint> points;
  final List<ChartPoint>? secondPoints; // optional second series (comparison)
  final Color color;
  final Color secondColor;
  final double height;
  final double? maxY;
  final bool rotateLabels;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return const SizedBox(height: 80, child: Center(child: Text('No data recorded yet')));
    final all = [...points.map((p) => p.value), ...?secondPoints?.map((p) => p.value)];
    final top = maxY ?? (all.reduce(math.max) * 1.15).ceilToDouble();
    final barWidth = secondPoints == null ? (points.length > 12 ? 8.0 : 16.0) : 12.0;

    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          maxY: top <= 0 ? 1 : top,
          gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.border, strokeWidth: 1)),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                getTitlesWidget: (value, meta) => Text(value.toStringAsFixed(0), style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: rotateLabels ? 46 : 26,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i < 0 || i >= points.length) return const SizedBox.shrink();
                  final text = Text(points[i].label, style: const TextStyle(fontSize: 9, color: AppColors.textMuted));
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: rotateLabels ? Transform.rotate(angle: -0.6, child: text) : text,
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < points.length; i++)
              BarChartGroupData(
                x: i,
                barsSpace: 4,
                barRods: [
                  if (secondPoints != null)
                    BarChartRodData(toY: secondPoints![i].value, color: secondColor, width: barWidth, borderRadius: BorderRadius.circular(4)),
                  BarChartRodData(toY: points[i].value, color: color, width: barWidth, borderRadius: BorderRadius.circular(4)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
