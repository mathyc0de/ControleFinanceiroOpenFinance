import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/domain.dart';
import '../../ui/design.dart';
import '../../ui/format.dart';
import '../home/tab_list.dart';
import '../transactions/ledger_providers.dart';
import 'category_bars.dart';
import 'kpi_card.dart';
import 'series_chart.dart';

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
    final today = ref.watch(todayProvider);
    final shown = shownValue(data);
    final view = shown == null ? null : summaryOf(shown, _month, today);
    return TabList(
      title: 'Resumo',
      subtitle: view == null ? null : _monthPicker(context, view),
      children: view == null ? asyncPlaceholder(data) : _content(context, shown!, view, today),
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
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: minTapTarget),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(longMonthLabel(v.month), style: AppText.subheadline.copyWith(color: c.accent)),
              ),
              Icon(Icons.expand_more_rounded, size: 18, color: c.accent),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, Ledger data, SummaryView v, String today) {
    final c = context.colors;
    final cards = {for (final c in v.checks) c.accountId};
    return [
      const SizedBox(height: AppSpace.sm),
      KpiCard(
        v.month == monthOf(today) ? 'Consumo em ${monthName(v.month)} até hoje' : 'Consumo em ${monthName(v.month)}',
        v.spent,
        valueKey: const Key('kpiSpent'),
        lead: true,
      ),
      const SizedBox(height: AppSpace.sm),
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: KpiCard(
                '${capitalized(monthName(monthAdd(v.month, -1)))} (mês inteiro)',
                v.previous,
                valueKey: const Key('kpiPrevious'),
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(child: KpiCard('Entradas', v.income, valueKey: const Key('kpiIncome'))),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.sm, AppSpace.lg, 0),
        child: Text(
          'Pela data de cada compra. O "Gastos do mês" da aba Mês atual conta o cartão pela fatura '
          'que vence no mês, por isso os valores diferem.',
          style: AppText.footnote.copyWith(color: c.labelSecondary),
        ),
      ),
      Section(
        header: 'Por categoria',
        total: brl(v.spent),
        note: '${monthLabel(v.month)} × mês anterior',
        padded: v.categories.isNotEmpty,
        children: [if (v.categories.isEmpty) const EmptyRow('Nenhum gasto neste mês.') else CategoryBars(v.categories)],
      ),
      Section(
        header: 'Maiores favorecidos',
        note: monthLabel(v.month),
        children: v.top.isEmpty
            ? [const EmptyRow('Nenhum gasto neste mês.')]
            : [
                for (final (i, r) in v.top.indexed)
                  AmountTile(
                    key: Key('top-$i'),
                    leading: SizedBox(
                      width: 24,
                      child: Text(
                        '${i + 1}',
                        textAlign: TextAlign.center,
                        style: AppText.headline.copyWith(color: c.labelSecondary, fontFeatures: tabular),
                      ),
                    ),
                    title: r.counterparty,
                    subtitle: Text(plural(r.count, 'transação', 'transações')),
                    amount: brl(r.total),
                  ),
              ],
      ),
      Section(
        header: 'Gastos × entradas',
        note: 'até 12 meses, desde o primeiro com dados',
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.sm, AppSpace.lg, AppSpace.lg, 0),
            child: SeriesChart(v.series),
          ),
        ],
      ),
      Section(
        header: 'Conferência das faturas',
        footer:
            'Total oficial da fatura × soma das transações atribuídas a ela (inclusive as "Não contar"); '
            'até 1 centavo de diferença confere.',
        children: v.checks.isEmpty
            ? [const EmptyRow('Nenhuma fatura oficial ainda.')]
            : [
                for (final r in v.checks)
                  AmountTile(
                    leading: r.matches
                        ? const IconTile(Icons.check_circle_rounded, tone: Tone.positive)
                        : const IconTile(Icons.info_rounded, tone: Tone.warning),
                    title:
                        monthLabel(r.billMonth) +
                        (cards.length > 1 ? ' · ${data.accountLabelOf(r.accountId, accountTypeCredit)}' : ''),
                    subtitle: Text(
                      'transações ${brl(r.transactions)}'
                      '${r.matches ? ' · confere' : ' · diferença ${brl(r.difference)}'}',
                    ),
                    amount: brl(r.total),
                  ),
              ],
      ),
    ];
  }
}
