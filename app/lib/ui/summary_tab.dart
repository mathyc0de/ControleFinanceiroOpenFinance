import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/connection_check.dart';
import '../domain/domain.dart';
import '../providers.dart';
import 'design.dart';
import 'widgets.dart';

/// "1,2 mil", "15 mil", "800" (eixo do gráfico, em reais).
String compactBrl(double v) {
  final a = v.abs();
  if (a < 1000) return '${v.round()}';
  final k = v / 1000;
  return '${(a >= 10000 ? k.toStringAsFixed(0) : k.toStringAsFixed(1)).replaceAll('.', ',')} mil';
}

/// Aba "Resumo": gasto por categoria × mês anterior, maiores favorecidos, série de
/// 12 meses e conferência das faturas, para o mês escolhido.
class SummaryTab extends ConsumerStatefulWidget {
  const SummaryTab({super.key});

  @override
  ConsumerState<SummaryTab> createState() => _SummaryTabState();
}

class _SummaryTabState extends ConsumerState<SummaryTab> {
  String? _month;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(localDataProvider);
    final today = todayLocal(ref.watch(clockProvider)());
    final shown = shownValue(data);
    final view = shown == null ? null : summaryOf(shown, _month, today);
    return TabList(
      title: 'Resumo',
      subtitle: view == null ? null : _monthPicker(context, view),
      children: view == null ? asyncPlaceholder(data) : _content(context, shown!, view),
    );
  }

  /// O mês do resumo, como um menu no subtítulo.
  Widget _monthPicker(BuildContext context, SummaryView v) {
    final c = context.colors;
    return Align(
      alignment: Alignment.centerLeft,
      child: PopupMenuButton<String>(
        key: const Key('summaryMonth'),
        tooltip: 'Mês',
        initialValue: v.month,
        onSelected: (m) => setState(() => _month = m),
        itemBuilder: (_) => [for (final m in v.months) PopupMenuItem(value: m, child: Text(monthLabel(m)))],
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(longMonthLabel(v.month), style: AppText.subheadline.copyWith(color: c.accent)),
              Icon(Icons.expand_more_rounded, size: 18, color: c.accent),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, LocalData data, SummaryView v) {
    final c = context.colors;
    final cards = {for (final c in v.checks) c.accountId};
    return [
      const SizedBox(height: 8),
      _Kpi('Gasto no mês', v.spent, valueKey: const Key('kpiSpent'), lead: true),
      const SizedBox(height: 8),
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _Kpi('Mês anterior', v.previous, valueKey: const Key('kpiPrevious'))),
            const SizedBox(width: 8),
            Expanded(child: _Kpi('Entradas', v.income, valueKey: const Key('kpiIncome'))),
          ],
        ),
      ),
      Section(
        header: 'Gasto por categoria — ${monthLabel(v.month)}',
        prominent: true,
        padded: v.categories.isNotEmpty,
        children: [
          if (v.categories.isEmpty)
            const ListTile(title: Text('Nenhum gasto neste mês.'))
          else
            _CategoryBars(v.categories),
        ],
      ),
      Section(
        header: 'Maiores favorecidos',
        prominent: true,
        children: v.top.isEmpty
            ? [const ListTile(title: Text('Nenhum gasto neste mês.'))]
            : [
                for (final (i, r) in v.top.indexed)
                  ListTile(
                    leading: SizedBox(
                      width: 24,
                      child: Text(
                        '${i + 1}',
                        textAlign: TextAlign.center,
                        style: AppText.headline.copyWith(color: c.labelSecondary, fontFeatures: tabular),
                      ),
                    ),
                    title: Text(r.counterparty),
                    subtitle: Text('${r.count} ${r.count == 1 ? 'transação' : 'transações'}'),
                    trailing: Text(brl(r.total)),
                  ),
              ],
      ),
      Section(
        header: 'Gastos × entradas — últimos 12 meses',
        prominent: true,
        children: [Padding(padding: const EdgeInsets.fromLTRB(8, 16, 16, 0), child: _SeriesChart(v.series))],
      ),
      Section(
        header: 'Conferência das faturas',
        prominent: true,
        footer:
            'Total oficial da fatura × soma das transações atribuídas a ela (inclusive as "Não contar"); '
            'até 1 centavo de diferença confere.',
        children: v.checks.isEmpty
            ? [const ListTile(title: Text('Nenhuma fatura oficial ainda.'))]
            : [
                for (final r in v.checks)
                  ListTile(
                    leading: r.difference.abs() <= 0.015
                        ? const IconTile(Icons.check_circle_rounded, tone: Tone.positive)
                        : const IconTile(Icons.info_rounded, tone: Tone.warning),
                    title: Text(
                      monthLabel(r.billMonth) +
                          (cards.length > 1
                              ? ' · ${accountLabel(accountTypeCredit, data.accounts[r.accountId]?.name ?? '')}'
                              : ''),
                    ),
                    subtitle: Text(
                      'transações ${brl(r.transactions)}'
                      '${r.difference.abs() <= 0.015 ? ' · confere' : ' · diferença ${brl(r.difference)}'}',
                    ),
                    trailing: Text(brl(r.total)),
                  ),
              ],
      ),
    ];
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi(this.label, this.value, {required this.valueKey, this.lead = false});

  final Key valueKey;
  final String label;
  final double value;
  final bool lead;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(color: c.bgElevated, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppText.caption1.copyWith(color: lead ? c.accent : c.labelSecondary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              brl(value),
              key: valueKey,
              style: (lead ? AppText.largeTitle : AppText.title2).copyWith(
                color: c.label,
                fontWeight: FontWeight.w700,
                fontFeatures: tabular,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "+R$ 10,00", "-R$ 5,00" ou "igual".
String _change(double c) => c > 0
    ? '+${brl(c)}'
    : c < 0
    ? brl(c)
    : 'igual';

/// Barras horizontais ordenadas (maior primeiro), uma cor só; abaixo de cada uma, o mês
/// anterior e a variação em texto. As categorias sem gasto no mês (só no anterior)
/// ficam numa lista recolhida.
class _CategoryBars extends StatelessWidget {
  const _CategoryBars(this.all);

  final List<CategoryRow> all;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final c = context.colors;
    final rows = all.where((r) => r.current.abs() > 0.005).toList();
    final onlyPrevious = all.where((r) => r.current.abs() <= 0.005).toList();
    final maxValue = rows.fold<double>(0, (m, r) => r.current > m ? r.current : m);
    return Column(
      children: [
        if (rows.isEmpty) const ListTile(contentPadding: EdgeInsets.zero, title: Text('Nenhum gasto neste mês.')),
        for (final (i, r) in rows.indexed)
          Padding(
            key: Key('cat-${r.category}'),
            padding: EdgeInsets.only(top: i == 0 ? 0 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(r.category)),
                    Text(
                      brl(r.current),
                      style: AppText.body.copyWith(fontWeight: FontWeight.w600, fontFeatures: tabular),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LayoutBuilder(
                  builder: (_, box) {
                    final frac = maxValue > 0 && r.current > 0 ? r.current / maxValue : 0.0;
                    return Stack(
                      children: [
                        Container(
                          height: 8,
                          decoration: BoxDecoration(color: c.fill, borderRadius: BorderRadius.circular(4)),
                        ),
                        Container(
                          width: box.maxWidth * frac,
                          height: 8,
                          decoration: BoxDecoration(color: c.chartSpent, borderRadius: BorderRadius.circular(4)),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 4),
                Text(
                  'mês anterior ${brl(r.previous)} · ${_change(r.change)}',
                  style: text.bodySmall?.copyWith(fontFeatures: tabular),
                ),
              ],
            ),
          ),
        if (onlyPrevious.isNotEmpty)
          ExpansionTile(
            key: const Key('onlyPrevious'),
            tilePadding: EdgeInsets.zero,
            title: Text(
              '${onlyPrevious.length} ${onlyPrevious.length == 1 ? 'categoria' : 'categorias'} '
              'só no mês anterior',
              style: text.bodyMedium?.copyWith(color: c.labelSecondary),
            ),
            children: [
              for (final r in onlyPrevious)
                ListTile(
                  key: Key('cat-${r.category}'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(r.category),
                  trailing: Text('mês anterior ${brl(r.previous)}', style: text.bodySmall),
                ),
            ],
          ),
      ],
    );
  }
}

/// Linhas de gastos e entradas nos últimos 12 meses (um eixo só), com legenda, toque
/// para ver os valores e a tabela.
class _SeriesChart extends StatelessWidget {
  const _SeriesChart(this.series);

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
      isCurved: false,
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
