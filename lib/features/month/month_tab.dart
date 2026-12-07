import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/domain.dart';
import '../../ui/design.dart';
import '../../ui/format.dart';
import '../home/tab_list.dart';
import '../transactions/item_sections.dart';
import '../transactions/ledger_providers.dart';
import 'month_providers.dart';
import 'salary_dialog.dart';

/// Aba "Mês atual": salário, gastos do mês, "Resta no mês", o detalhamento e os itens
/// já lançados (fatura que vence no mês + Pix/débitos da conta).
class MonthTab extends ConsumerWidget {
  const MonthTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(currentMonthProvider);
    final now = monthOf(ref.watch(todayProvider));
    return TabList(
      title: 'Mês atual',
      subtitle: Text(longMonthLabel(now)),
      children: switch (shownValue(month)) {
        final fc? => _month(context, ref, fc),
        null => asyncPlaceholder(month),
      },
    );
  }

  List<Widget> _month(BuildContext context, WidgetRef ref, MonthForecast fc) {
    final c = context.colors;
    final accounts = ref.watch(localDataProvider).value?.accounts ?? const {};
    final hasSalary = (ref.watch(salaryProvider).value ?? 0) > 0;
    void edit() => editSalary(context, ref);
    return [
      Section(
        children: [
          if (hasSalary)
            HeroAmount(
              label: 'Resta no mês',
              amount: brl(fc.remaining),
              amountKey: const Key('remaining'),
              negative: fc.remaining < 0,
              caption: 'de ${brl(fc.salary)} de salário',
              progress: fc.total / fc.salary,
              progressLabel: 'Gastos do mês em relação ao salário',
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.xl, AppSpace.lg, AppSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Resta no mês',
                    style: AppText.subheadline.copyWith(color: c.labelSecondary, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    'Informe o salário líquido para ver quanto ainda dá para gastar.',
                    style: AppText.subheadline.copyWith(color: c.labelSecondary),
                  ),
                  const SizedBox(height: AppSpace.md),
                  FilledButton.tonal(onPressed: edit, child: const Text('Informe o salário')),
                ],
              ),
            ),
          AmountRow(
            label: 'Salário líquido mensal',
            value: hasSalary ? brl(fc.salary) : '—',
            trailing: IconButton(
              key: const Key('editSalary'),
              tooltip: 'Alterar salário',
              icon: const Icon(Icons.edit_rounded, size: 20),
              onPressed: edit,
            ),
          ),
          AmountRow(label: 'Gastos do mês', value: brl(fc.total), valueKey: const Key('total'), bold: true),
        ],
      ),
      Section(
        header: 'Detalhamento dos gastos',
        total: brl(fc.total),
        children: [
          for (final l in fc.lines)
            AmountTile(
              title: l.label,
              subtitle: l.estimate
                  ? Padding(
                      padding: const EdgeInsets.only(top: AppSpace.xxs),
                      child: Wrap(
                        spacing: AppSpace.sm,
                        runSpacing: AppSpace.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Pill('Estimativa', tone: Tone.accent),
                          Text(l.detail),
                        ],
                      ),
                    )
                  : Text(l.detail),
              amount: brl(l.amount),
            ),
        ],
      ),
      if (fc.predicted.isNotEmpty)
        PredictedSection(
          total: round2(sumOf(fc.predicted, (r) => r.amount)),
          predicted: fc.predicted,
          accounts: accounts,
        ),
      _itemSection(
        'Fatura do cartão',
        'vence em ${monthLabel(fc.month)}',
        fc.cardItems,
        accounts,
        'Nenhuma compra nesta fatura.',
      ),
      _itemSection(
        'Pix e débitos da conta',
        'até hoje',
        fc.bankItems,
        accounts,
        'Nenhum Pix ou débito neste mês.',
        footer: 'Toque num item para não contar ou marcar como recorrente.',
      ),
    ];
  }

  /// "Fatura do cartão ........ R$ 120,00" / "vence em dez/2026 · 3 itens · + R$ 50,00
  /// em "Não contar"" e a lista.
  Widget _itemSection(
    String title,
    String when,
    ItemGroup group,
    Map<String, Account> accounts,
    String empty, {
    String? footer,
  }) => ItemsSection(
    header: title,
    total: brl(group.total),
    note: [
      when,
      plural(group.count, 'item', 'itens'),
      if (group.ignoredTotal != 0) '+ ${brl(group.ignoredTotal)} em "Não contar"',
    ].join(' · '),
    footer: footer,
    items: group.list,
    accounts: accounts,
    empty: empty,
  );
}
