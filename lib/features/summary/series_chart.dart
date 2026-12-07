import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/domain.dart';
import '../../ui/design.dart';
import '../../ui/format.dart';

/// Linhas de gastos e entradas nos últimos 12 meses (um eixo só), com legenda, toque
/// para ver os valores e a tabela.
class SeriesChart extends StatelessWidget {
  const SeriesChart(this.series, {super.key});

  final List<MonthPoint> series;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final c = context.colors;
    final spentColor = c.chartSpent;
    final incomeColor = c.chartIncome;
    final muted = AppText.caption1.copyWith(color: c.labelSecondary, fontFeatures: tabular);
    final grid = c.separatorOpaque;
    final maxY = series.fold<double>(0, (m, p) => [m, p.spent, p.income].reduce((a, b) => a > b ? a : b));
    final top = maxY <= 0 ? 1000.0 : maxY * 1.1;
    LineChartBarData line(Color color, double Function(MonthPoint) y) => LineChartBarData(
      spots: [for (final (i, p) in series.indexed) FlSpot(i.toDouble(), y(p))],
      color: color,
      barWidth: 2.5,
      dotData: FlDotData(
        getDotPainter: (_, _, _, _) =>
            FlDotCirclePainter(radius: 3.5, color: color, strokeWidth: 2, strokeColor: c.bgElevated),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 8),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            children: [
              _legend('Gastos', spentColor, text),
              _legend('Entradas', incomeColor, text),
              Text('em reais', style: muted),
            ],
          ),
        ),
        SizedBox(
          height: 220,
          child: LineChart(
            LineChartData(
              minY: 0,
              maxY: top,
              minX: 0,
              maxX: (series.length - 1).toDouble(),
              gridData: FlGridData(
                drawVerticalLine: false,
                horizontalInterval: top / 4,
                getDrawingHorizontalLine: (_) => FlLine(color: grid, strokeWidth: 0.5),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 52,
                    interval: top / 4,
                    getTitlesWidget: (v, meta) => v >= top
                        ? const SizedBox.shrink()
                        : SideTitleWidget(
                            meta: meta,
                            child: Text(compactBrl(v), style: muted),
                          ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: 1,
                    reservedSize: 28,
                    getTitlesWidget: (v, meta) {
                      final i = v.round();
                      if (i < 0 || i >= series.length || (series.length - 1 - i).isOdd) {
                        return const SizedBox.shrink();
                      }
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(monthLabel(series[i].month).substring(0, 3), style: muted),
                      );
                    },
                  ),
                ),
              ),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  fitInsideHorizontally: true,
                  fitInsideVertically: true,
                  maxContentWidth: 180,
                  getTooltipColor: (_) => Theme.of(context).colorScheme.inverseSurface,
                  tooltipBorderRadius: BorderRadius.circular(12),
                  getTooltipItems: (spots) => [
                    for (final s in spots)
                      LineTooltipItem(
                        '${s.barIndex == 0 ? '${monthLabel(series[s.x.round()].month)}\n' : ''}'
                        '${s.barIndex == 0 ? 'Gastos' : 'Entradas'}: ${brl(s.y)}',
                        AppText.footnote.copyWith(
                          color: Theme.of(context).colorScheme.onInverseSurface,
                          fontFeatures: tabular,
                        ),
                      ),
                  ],
                ),
              ),
              lineBarsData: [line(spentColor, (p) => p.spent), line(incomeColor, (p) => p.income)],
            ),
          ),
        ),
        ExpansionTile(
          key: const Key('seriesTable'),
          tilePadding: const EdgeInsets.symmetric(horizontal: 8),
          title: const Text('Ver tabela'),
          children: [
            Table(
              columnWidths: const {0: FlexColumnWidth(1.2), 1: FlexColumnWidth(), 2: FlexColumnWidth()},
              children: [
                TableRow(
                  children: [
                    _cell('Mês', text.labelMedium),
                    _cell('Gastos', text.labelMedium, right: true),
                    _cell('Entradas', text.labelMedium, right: true),
                  ],
                ),
                for (final p in series.reversed)
                  TableRow(
                    children: [
                      _cell(monthLabel(p.month), text.bodySmall),
                      _cell(brl(p.spent), text.bodySmall?.copyWith(fontFeatures: tabular), right: true),
                      _cell(brl(p.income), text.bodySmall?.copyWith(fontFeatures: tabular), right: true),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ],
    );
  }

  static Widget _legend(String label, Color color, TextTheme text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
      ),
      const SizedBox(width: 6),
      Text(label, style: text.bodySmall),
    ],
  );

  static Widget _cell(String s, TextStyle? style, {bool right = false}) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    child: Text(s, style: style, textAlign: right ? TextAlign.right : TextAlign.left),
  );
}
