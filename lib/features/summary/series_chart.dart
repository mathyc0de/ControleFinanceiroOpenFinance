import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/domain.dart';
import '../../ui/design.dart';
import '../../ui/format.dart';

/// Linhas de gastos e entradas nos últimos 12 meses (um eixo só), com legenda, toque
/// para ver os valores e a tabela. Começa no primeiro mês com dados (antes dele não há
/// histórico, e não zero); o eixo usa passos redondos.
class SeriesChart extends StatelessWidget {
  SeriesChart(List<MonthPoint> all, {super.key}) : series = _fromFirstData(all);

  final List<MonthPoint> series;

  static List<MonthPoint> _fromFirstData(List<MonthPoint> all) {
    final first = all.indexWhere((p) => p.spent != 0 || p.income != 0);
    return first <= 0 ? all : all.sublist(first);
  }

  /// O gráfico em palavras, para o leitor de tela.
  String get description {
    if (series.isEmpty) return 'Gráfico sem dados.';
    MonthPoint maxBy(double Function(MonthPoint) f) => series.reduce((a, b) => f(b) > f(a) ? b : a);
    final spent = maxBy((p) => p.spent);
    final income = maxBy((p) => p.income);
    final last = series.last;
    return 'Gráfico de gastos e entradas de ${monthLabel(series.first.month)} a ${monthLabel(last.month)}. '
        'Maior gasto em ${monthLabel(spent.month)}: ${brl(spent.spent)}. '
        'Maior entrada em ${monthLabel(income.month)}: ${brl(income.income)}. '
        'Em ${monthLabel(last.month)}: gastos de ${brl(last.spent)} e entradas de ${brl(last.income)}. '
        'Os valores de cada mês estão em "Ver tabela".';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final spentColor = c.chartSpent;
    final incomeColor = c.chartIncome;
    final small = AppText.footnote.copyWith(color: c.labelSecondary);
    final head = AppText.footnote.copyWith(color: c.labelSecondary, fontWeight: FontWeight.w600);
    final muted = AppText.caption1.copyWith(color: c.labelSecondary, fontFeatures: tabular);
    final grid = c.separatorOpaque;
    final maxY = series.fold<double>(0, (m, p) => [m, p.spent, p.income].reduce((a, b) => a > b ? a : b));
    final step = niceStep(maxY);
    // o teto é o primeiro passo redondo acima do maior valor, com folga para o ponto
    final top = maxY <= 0 ? step * 4 : ((maxY * 1.05) / step).ceil() * step;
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
          padding: const EdgeInsets.only(left: AppSpace.sm, bottom: AppSpace.sm),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            children: [
              _legend('Gastos', spentColor, c),
              _legend('Entradas', incomeColor, c),
              Text('em reais', style: muted),
            ],
          ),
        ),
        Semantics(
          label: description,
          excludeSemantics: true,
          child: SizedBox(
            height: 220,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: top,
                minX: 0,
                maxX: series.length < 2 ? 1 : (series.length - 1).toDouble(),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: step,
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
                      interval: step,
                      getTitlesWidget: (v, meta) => v > top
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
                    tooltipBorderRadius: BorderRadius.circular(AppRadius.md),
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
        ),
        ExpansionTile(
          key: const Key('seriesTable'),
          tilePadding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
          title: const Text('Ver tabela'),
          children: [
            Table(
              columnWidths: const {0: FlexColumnWidth(1.2), 1: FlexColumnWidth(), 2: FlexColumnWidth()},
              children: [
                TableRow(
                  children: [
                    _cell('Mês', head),
                    _cell('Gastos', head, right: true),
                    _cell('Entradas', head, right: true),
                  ],
                ),
                for (final p in series.reversed)
                  TableRow(
                    children: [
                      _cell(monthLabel(p.month), small),
                      _cell(brl(p.spent), small.copyWith(fontFeatures: tabular), right: true),
                      _cell(brl(p.income), small.copyWith(fontFeatures: tabular), right: true),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.sm),
          ],
        ),
      ],
    );
  }

  static Widget _legend(String label, Color color, AppColors c) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(AppRadius.capsule)),
      ),
      const SizedBox(width: AppSpace.sm),
      Text(label, style: AppText.footnote.copyWith(color: c.labelSecondary)),
    ],
  );

  static Widget _cell(String s, TextStyle style, {bool right = false}) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm, vertical: AppSpace.xs),
    child: Text(s, style: style, textAlign: right ? TextAlign.right : TextAlign.left),
  );
}
