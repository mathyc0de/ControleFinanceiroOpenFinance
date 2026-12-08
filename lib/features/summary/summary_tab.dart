import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/domain.dart';
import '../../ui/design.dart';
import '../../ui/format.dart';
import '../home/tab_list.dart';
import '../transactions/ledger_providers.dart';
import 'category_bars.dart';
import 'series_chart.dart';

/// Aba "Resumo", para o mês escolhido: o gasto (com o mês anterior ao lado), por
/// categoria, os maiores favorecidos e a série de 12 meses. As faturas que não batem com
/// o total oficial do banco aparecem no fim, só quando houver alguma.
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
    final mismatches = v.checks.where((r) => !r.matches).toList();
    final previous = capitalized(monthName(monthAdd(v.month, -1)));
    return [
      Section(
        children: [
          HeroAmount(
            label: v.month == monthOf(today) ? 'Gastos até hoje' : 'Gastos no mês',
            amount: brl(v.spent),
            amountKey: const Key('kpiSpent'),
            caption: '$previous inteiro: ${brl(v.previous)}',
          ),
        ],
      ),
      Section(
        header: 'Por categoria',
        padded: v.categories.isNotEmpty,
        children: [if (v.categories.isEmpty) const EmptyRow('Nenhum gasto neste mês.') else CategoryBars(v.categories)],
      ),
      Section(
        header: 'Maiores favorecidos',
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
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.sm, AppSpace.lg, AppSpace.lg, 0),
            child: SeriesChart(v.series),
          ),
        ],
      ),
      // a conferência só aparece quando alguma fatura não bate com o total oficial
      if (mismatches.isNotEmpty)
        Section(
          header: 'Faturas que não conferem',
          footer: 'Total oficial do banco × soma das transações da fatura.',
          children: [
            for (final r in mismatches)
              AmountTile(
                leading: const IconTile(Icons.info_rounded, tone: Tone.warning),
                title:
                    monthLabel(r.billMonth) +
                    (cards.length > 1 ? ' · ${data.accountLabelOf(r.accountId, accountTypeCredit)}' : ''),
                subtitle: Text('diferença de ${brl(r.difference)}'),
                amount: brl(r.total),
              ),
          ],
        ),
    ];
  }
}
