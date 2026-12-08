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

/// Aba "Mês atual": quanto resta do salário, de onde vêm os gastos do mês, as
/// recorrentes que ainda vão sair e os Pix/débitos da conta. A lista da fatura do cartão
/// fica na aba Faturas (`onOpenBills` leva até ela).
class MonthTab extends ConsumerWidget {
  const MonthTab({super.key, this.onOpenBills});

  /// Abre a aba Faturas.
  final VoidCallback? onOpenBills;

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
              action: IconButton(
                key: const Key('editSalary'),
                tooltip: 'Alterar salário',
                icon: Icon(Icons.edit_rounded, size: 20, color: c.accent),
                onPressed: edit,
              ),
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
                  FilledButton.tonal(
                    key: const Key('editSalary'),
                    onPressed: edit,
                    child: const Text('Informe o salário'),
                  ),
                ],
              ),
            ),
        ],
      ),
      Section(
        header: 'Gastos do mês',
        total: brl(fc.total),
        totalKey: const Key('total'),
        children: [
          for (final l in fc.lines)
            AmountTile(
              title: l.label,
              subtitle: _lineNote(l),
              amount: brl(l.amount),
              trailing: l.card && onOpenBills != null ? const Chevron() : null,
              onTap: l.card ? onOpenBills : null,
            ),
        ],
      ),
      if (fc.predicted.isNotEmpty) PredictedSection(predicted: fc.predicted, accounts: accounts),
      ItemsSection(
        header: 'Pix e débitos da conta',
        total: brl(fc.bankItems.total),
        note: [
          plural(fc.bankItems.count, 'item', 'itens'),
          if (fc.bankItems.ignoredTotal != 0) '+ ${brl(fc.bankItems.ignoredTotal)} em "Não contar"',
        ].join(' · '),
        footer: 'Toque num item para não contar ou marcar como recorrente.',
        items: fc.bankItems.list,
        accounts: accounts,
        empty: 'Nenhum Pix ou débito neste mês.',
      ),
    ];
  }

  /// "3 parcelas" e/ou o selo "Estimativa"; nada quando o rótulo basta.
  static Widget? _lineNote(ForecastLine l) {
    if (!l.estimate) return l.detail.isEmpty ? null : Text(l.detail);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.xxs),
      child: Wrap(
        spacing: AppSpace.sm,
        runSpacing: AppSpace.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Pill('Estimativa', tone: Tone.accent),
          if (l.detail.isNotEmpty) Text(l.detail),
        ],
      ),
    );
  }
}
