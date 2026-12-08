import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/domain.dart';
import '../../ui/design.dart';
import '../../ui/format.dart';
import '../home/tab_list.dart';
import '../transactions/item_sections.dart';
import '../transactions/ledger_providers.dart';
import 'bills_providers.dart';

/// Aba "Faturas": a atual (vence no mês corrente) e a próxima, com o total de todos os
/// cartões, a composição, o recorte por cartão e as compras. O total oficial do banco só
/// aparece quando não bate com a soma.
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
      title: 'Faturas',
      children: switch (shownValue(bills)) {
        final list? => _content(list),
        null => asyncPlaceholder(bills),
      },
    );
  }

  List<Widget> _content(List<BillPeriod> list) {
    final accounts = ref.watch(localDataProvider).value?.accounts ?? const {};
    final screen = list[_selected];
    final b = screen.all;
    final status = billStatus(b);
    final cards = [
      for (final e in screen.byCard.entries)
        if (e.value.launched != 0 || e.value.predictedTotal != 0 || e.value.officialTotal != null) e,
    ];
    return [
      Padding(
        padding: const EdgeInsets.only(top: AppSpace.sm, bottom: AppSpace.xs),
        child: Segmented(
          segments: [
            for (final (i, s) in list.indexed)
              '${i == 0 ? 'Atual' : 'Próxima'} · ${monthLabel(s.all.billMonth).split('/').first}',
          ],
          selected: _selected,
          onChanged: (i) => setState(() => _selected = i),
        ),
      ),
      Section(
        children: [
          HeroAmount(
            label: b.closed ? 'Total da fatura' : 'Total previsto',
            amount: brl(b.total),
            amountKey: const Key('billTotal'),
            caption: status.isEmpty ? null : capitalized(status),
          ),
          // o total oficial só aparece quando não bate com a soma das transações
          if (b.officialTotal case final official? when (official - b.total).abs() > 0.01)
            AmountRow(label: 'Total informado pelo banco', value: brl(official), valueKey: const Key('billOfficial')),
        ],
      ),
      Section(
        header: 'Composição',
        children: [
          AmountRow(
            label: 'Parcelas',
            value: brl(b.installmentsTotal),
            note: [
              plural(b.installmentsCount, 'parcela', 'parcelas'),
              if (b.items.list.where((t) => t.tx.isProjected).length case final n when n > 0)
                plural(n, 'prevista', 'previstas'),
            ].join(' · '),
          ),
          AmountRow(label: 'Outras compras', value: brl(b.othersTotal)),
          if (b.predicted.isNotEmpty)
            AmountRow(
              label: 'Recorrentes previstas',
              value: brl(b.predictedTotal),
              note: b.predicted.map((r) => r.name).join(', '),
            ),
          if (b.items.ignoredTotal != 0)
            AmountRow(label: '"Não contar" (fora do total)', value: brl(b.items.ignoredTotal)),
        ],
      ),
      if (cards.length > 1)
        Section(
          header: 'Por cartão',
          children: [
            for (final MapEntry(key: id, value: c) in cards)
              AmountTile(
                leading: const IconTile(Icons.credit_card_rounded),
                title: accountLabel(accountTypeCredit, accounts[id]?.name ?? ''),
                subtitle: billStatus(c).isEmpty ? null : Text(capitalized(billStatus(c))),
                amount: brl(c.total),
              ),
          ],
        ),
      ItemsSection(
        header: 'Compras',
        note: plural(b.items.count, 'item', 'itens'),
        items: b.items.list,
        accounts: accounts,
        empty: 'Nenhuma compra lançada nesta fatura.',
      ),
    ];
  }
}
