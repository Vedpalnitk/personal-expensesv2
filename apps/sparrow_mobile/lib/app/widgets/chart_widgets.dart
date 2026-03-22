// ignore_for_file: curly_braces_in_flow_control_structures, deprecated_member_use

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/demo_data.dart';
import '../design/app_text_styles.dart';
import '../design/design_tokens.dart';

class IncomeExpenseChart extends StatelessWidget {
  const IncomeExpenseChart({super.key, required this.points});

  final List<TrendPoint> points;

  @override
  Widget build(BuildContext context) {
    final double maxY =
        points
            .expand((point) => [point.income, point.expense])
            .reduce((value, element) => value > element ? value : element) *
        1.18;

    return SizedBox(
      height: 220,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (points.length - 1).toDouble(),
          minY: 0,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: Colors.white.withOpacity(0.10), strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 42,
                getTitlesWidget: (value, meta) => Text(
                  '\$${(value / 1000).round()}k',
                  style: SparrowTextStyles.chartAxis(context),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final int index = value.toInt();
                  if (index < 0 || index >= points.length)
                    return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      points[index].label,
                      style: SparrowTextStyles.chartAxis(context),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (int index = 0; index < points.length; index++)
                  FlSpot(index.toDouble(), points[index].income),
              ],
              isCurved: true,
              color: SparrowColors.emerald,
              barWidth: 3,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: SparrowColors.emerald.withOpacity(0.14),
              ),
            ),
            LineChartBarData(
              spots: [
                for (int index = 0; index < points.length; index++)
                  FlSpot(index.toDouble(), points[index].expense),
              ],
              isCurved: true,
              color: SparrowColors.rose,
              barWidth: 3,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: SparrowColors.rose.withOpacity(0.10),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BudgetComparisonChart extends StatelessWidget {
  const BudgetComparisonChart({super.key, required this.rows});

  final List<BudgetRowData> rows;

  @override
  Widget build(BuildContext context) {
    final double maxY =
        rows
            .expand((row) => [row.budget, row.spent])
            .reduce((value, element) => value > element ? value : element) *
        1.2;

    return SizedBox(
      height: 240,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          alignment: BarChartAlignment.spaceAround,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: Colors.white.withOpacity(0.10), strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          barTouchData: const BarTouchData(enabled: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 42,
                getTitlesWidget: (value, meta) => Text(
                  '\$${value.round()}',
                  style: SparrowTextStyles.chartAxis(context),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final int index = value.toInt();
                  if (index < 0 || index >= rows.length)
                    return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      rows[index].label,
                      style: SparrowTextStyles.chartAxis(context),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (int index = 0; index < rows.length; index++)
              BarChartGroupData(
                x: index,
                barsSpace: 6,
                barRods: [
                  BarChartRodData(
                    toY: rows[index].budget,
                    width: 10,
                    borderRadius: BorderRadius.circular(8),
                    color: SparrowColors.cyan.withOpacity(0.82),
                  ),
                  BarChartRodData(
                    toY: rows[index].spent,
                    width: 10,
                    borderRadius: BorderRadius.circular(8),
                    color: SparrowColors.rose.withOpacity(0.88),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class AllocationPieChart extends StatelessWidget {
  const AllocationPieChart({super.key, required this.slices});

  final List<AllocationSlice> slices;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 220,
      child: PieChart(
        PieChartData(
          centerSpaceRadius: 46,
          sectionsSpace: 2,
          sections: [
            for (final AllocationSlice slice in slices)
              PieChartSectionData(
                color: slice.color,
                value: slice.value,
                title: '',
                radius: 56,
              ),
          ],
        ),
      ),
    );
  }
}

class CashflowBridgeChart extends StatelessWidget {
  const CashflowBridgeChart({super.key});

  @override
  Widget build(BuildContext context) {
    const List<double> values = [9500, -2800, -700, -200, 5800];
    const List<String> labels = [
      'Inflow',
      'Housing',
      'Insurance',
      'Goals',
      'Net',
    ];
    const List<Color> colors = [
      SparrowColors.emerald,
      SparrowColors.rose,
      SparrowColors.rose,
      SparrowColors.cyan,
      SparrowColors.indigo,
    ];

    return SizedBox(
      height: 220,
      child: BarChart(
        BarChartData(
          minY: -3200,
          maxY: 10000,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: Colors.white.withOpacity(0.10), strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          barTouchData: const BarTouchData(enabled: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 48,
                getTitlesWidget: (value, meta) => Text(
                  '\$${(value / 1000).toStringAsFixed(0)}k',
                  style: SparrowTextStyles.chartAxis(context),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final int index = value.toInt();
                  if (index < 0 || index >= labels.length)
                    return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      labels[index],
                      style: SparrowTextStyles.chartAxis(context),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (int index = 0; index < values.length; index++)
              BarChartGroupData(
                x: index,
                barRods: [
                  BarChartRodData(
                    fromY: values[index] < 0 ? values[index] : 0,
                    toY: values[index] > 0 ? values[index] : 0,
                    width: 16,
                    borderRadius: BorderRadius.circular(10),
                    color: colors[index],
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class NetWorthSparkline extends StatelessWidget {
  const NetWorthSparkline({
    super.key,
    required this.values,
    required this.labels,
    required this.currencyCode,
  });

  final List<double> values;
  final List<String> labels;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox(height: 64);

    final double minY = values.reduce((a, b) => a < b ? a : b) * 0.995;
    final double maxY = values.reduce((a, b) => a > b ? a : b) * 1.005;
    final NumberFormat formatter = NumberFormat.currency(
      symbol: currencyCode == 'INR' ? '₹' : '\$',
      decimalDigits: 0,
    );

    return SizedBox(
      height: 92,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (values.length - 1).toDouble(),
          minY: minY,
          maxY: maxY,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(
            show: true,
            border: Border(
              bottom: BorderSide(
                color: Colors.white.withOpacity(0.10),
                width: 1,
              ),
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 22,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  final int index = value.toInt();
                  if (index < 0 || index >= labels.length) {
                    return const SizedBox.shrink();
                  }
                  if (!_shouldShowNetWorthXAxisLabel(index, labels.length)) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    space: 8,
                    child: Text(
                      labels[index],
                      style: SparrowTextStyles.chartAxis(
                        context,
                        color: SparrowColors.textMuted.withOpacity(0.72),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            enabled: true,
            handleBuiltInTouches: true,
            touchSpotThreshold: 20,
            getTouchedSpotIndicator: (barData, spotIndexes) {
              return spotIndexes
                  .map(
                    (index) => TouchedSpotIndicatorData(
                      FlLine(
                        color: SparrowColors.cyan.withOpacity(0.22),
                        strokeWidth: 1.4,
                        dashArray: [3, 4],
                      ),
                      FlDotData(
                        getDotPainter: (spot, percent, bar, index) =>
                            FlDotCirclePainter(
                              radius: 4,
                              color: SparrowColors.cyan,
                              strokeWidth: 2,
                              strokeColor: Colors.white.withOpacity(0.9),
                            ),
                      ),
                    ),
                  )
                  .toList();
            },
            touchTooltipData: LineTouchTooltipData(
              tooltipBorderRadius: BorderRadius.circular(14),
              tooltipPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 7,
              ),
              tooltipMargin: 10,
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              tooltipBorder: BorderSide(color: Colors.white.withOpacity(0.10)),
              getTooltipColor: (_) => const Color.fromRGBO(6, 12, 31, 0.94),
              getTooltipItems: (touchedSpots) {
                return touchedSpots.map((spot) {
                  final int index = spot.x.toInt();
                  final String label = index >= 0 && index < labels.length
                      ? labels[index]
                      : '';
                  return LineTooltipItem(
                    '$label\n',
                    Theme.of(context).textTheme.labelSmall!.copyWith(
                      color: SparrowColors.textMuted,
                    ),
                    children: [
                      TextSpan(
                        text: formatter.format(spot.y),
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: SparrowColors.foreground,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  );
                }).toList();
              },
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (int index = 0; index < values.length; index++)
                  FlSpot(index.toDouble(), values[index]),
              ],
              isCurved: true,
              color: SparrowColors.cyan,
              barWidth: 2.2,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    SparrowColors.cyan.withOpacity(0.18),
                    SparrowColors.cyan.withOpacity(0.01),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

bool _shouldShowNetWorthXAxisLabel(int index, int total) {
  if (total <= 4) return true;
  final int midpoint = ((total - 1) / 2).round();
  return index == 0 || index == midpoint || index == total - 1;
}
