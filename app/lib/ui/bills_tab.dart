import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/connection_check.dart';
import '../domain/domain.dart';
import '../providers.dart';
import 'widgets.dart';

/// "fechada em 01/12" / "aberta, fecha em 28/12" (vazio sem ciclo conhecido).
String billStatus(BillView b) => b.closed
    ? 'fechada em ${shortDate(b.closeDate)}'
    : b.closeDate.isNotEmpty
    ? 'aberta, fecha em ${shortDate(b.closeDate)}'
    : '';

/// Aba "Faturas": a atual (vence no mês corrente) e a próxima, com os totais de
/// todos os cartões, o recorte por cartão, o total oficial do banco e os itens.
class BillsTab extends ConsumerStatefulWidget {
  const BillsTab({super.key});

  @override
  ConsumerState<BillsTab> createState() => _BillsTabState();
}

class _BillsTabState extends ConsumerState<BillsTab> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final bills = ref.watch(billsProvider);
    return TabList(
      children: switch (bills) {
        AsyncData(value: final list?) => _content(list),
        _ => asyncPlaceholder(bills),
      },
    );
  }

  List<Widget> _content(List<BillScreen> list) {
    final accounts = ref.watch(localDataProvider).value?.accounts ?? const {};
    final screen = list[_selected];
    final b = screen.all;
    final status = billStatus(b);
    final cards = [
      for (final e in screen.byCard.entries)
        if (e.value.launched != 0 || e.value.predictedTotal != 0 || e.value.officialTotal != null) e,
    ];
    return [
      SegmentedButton<int>(
        segments: [
          for (final (i, s) in list.indexed)
            ButtonSegment(value: i, label: Text('${i == 0 ? 'Atual' : 'Próxima'} · ${monthLabel(s.all.billMonth)}')),
        ],
        selected: {_selected},
        showSelectedIcon: false,
        onSelectionChanged: (s) => setState(() => _selected = s.first),
      ),
      SectionTitle('${screen.title} — vence em ${monthLabel(b.billMonth)}${status.isEmpty ? '' : ' ($status)'}'),
      Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              AmountRow(
                label: 'Parcelas',
                value: brl(b.installmentsTotal),
                note: [
                  '${b.installmentsCount} ${b.installmentsCount == 1 ? 'parcela' : 'parcelas'}',
                  if (b.items.where((t) => t.tx.isProjected).length case final n when n > 0)
                    '$n ${n == 1 ? 'prevista' : 'previstas'} (o banco ainda não mandou)',
                ].join('; '),
              ),
              AmountRow(
                label: 'Outras compras já lançadas',
                value: brl(b.othersTotal),
                note: 'compras à vista, estornos e encargos',
              ),
              if (b.predicted.isNotEmpty)
                AmountRow(
                  label: 'Recorrentes previstas',
                  value: brl(b.predictedTotal),
                  note: b.predicted.map((r) => r.name).join(', '),
                ),
              const Divider(),
              AmountRow(
                label: b.closed ? 'Total' : 'Total previsto',
                value: brl(b.total),
                valueKey: const Key('billTotal'),
                bold: true,
                note: !b.closed ? 'lançadas + recorrentes previstas; outras compras ainda podem entrar' : null,
              ),
              if (b.officialTotal != null)
                AmountRow(
                  label: 'Total oficial da fatura (banco)',
                  value: brl(b.officialTotal!),
                  valueKey: const Key('billOfficial'),
                ),
              if (b.ignoredTotal != 0) AmountRow(label: '"Não contar" (fora do total)', value: brl(b.ignoredTotal)),
            ],
          ),
        ),
      ),
      if (cards.length > 1) ...[
        const SectionTitle('Por cartão'),
        Card(
          child: Column(
            children: [
              for (final MapEntry(key: id, value: c) in cards)
                ListTile(
                  title: Text(accountLabel(accountTypeCredit, accounts[id]?.name ?? '')),
                  subtitle: Text(
                    [
                      billStatus(c),
                      if (c.officialTotal != null) 'oficial ${brl(c.officialTotal!)}',
                    ].where((s) => s.isNotEmpty).join(' · '),
                  ),
                  trailing: Text(brl(c.total), style: Theme.of(context).textTheme.titleMedium),
                ),
            ],
          ),
        ),
      ],
      if (b.predicted.isNotEmpty) ...[
        SectionTitle('Recorrentes previstas: ${brl(b.predictedTotal)}'),
        PredictedCard(predicted: b.predicted, accounts: accounts),
      ],
      SectionTitle('Itens: ${brl(b.itemsTotal)} (${b.itemsCount} ${b.itemsCount == 1 ? 'item' : 'itens'})'),
      ItemsCard(items: b.items, accounts: accounts, empty: 'Nenhuma compra lançada nesta fatura.'),
    ];
  }
}
