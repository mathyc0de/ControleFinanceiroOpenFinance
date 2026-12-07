import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/domain.dart';
import '../providers.dart';
import 'design.dart';
import 'widgets.dart';

/// Aba "Mês atual": salário, gastos do mês, "Resta no mês", o detalhamento e os itens
/// já lançados (fatura que vence no mês + Pix/débitos da conta).
class MonthTab extends ConsumerWidget {
  const MonthTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(currentMonthProvider);
    final now = monthOf(todayLocal(ref.watch(clockProvider)()));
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
    void edit() => _editSalary(context, ref);
    return [
      Section(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Resta no mês',
                  style: AppText.subheadline.copyWith(color: c.labelSecondary, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                if (hasSalary)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      brl(fc.remaining),
                      key: const Key('remaining'),
                      style: AppText.amountHero.copyWith(color: fc.remaining < 0 ? c.negative : c.label),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: FilledButton.tonal(onPressed: edit, child: const Text('Informe o salário')),
                  ),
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
        header: 'Detalhamento dos gastos do mês',
        prominent: true,
        children: [
          for (final l in fc.lines)
            ListTile(
              title: Text(l.estimate ? '${l.label} (estimativa)' : l.label),
              subtitle: Text(l.detail),
              trailing: Text(brl(l.amount)),
            ),
        ],
      ),
      if (fc.predicted.isNotEmpty)
        PredictedSection(
          header: 'Recorrentes previstas: ${brl(round2(sumOf(fc.predicted, (r) => r.amount)))}',
          predicted: fc.predicted,
          accounts: accounts,
        ),
      _itemSection(
        'Cartão: fatura que vence em ${monthLabel(fc.month)}',
        fc.items.where((t) => t.isCard).toList(),
        accounts,
        'Nenhuma compra nesta fatura.',
      ),
      _itemSection(
        'Conta: Pix e débitos até hoje',
        fc.items.where((t) => !t.isCard).toList(),
        accounts,
        'Nenhum Pix ou débito neste mês.',
        footer: 'Toque num item para não contar ou marcar como recorrente.',
      ),
    ];
  }

  /// "Cartão: ... · 3 · R$ 120,00 (+ R$ 50,00 em "Não contar")" e a lista.
  Widget _itemSection(
    String title,
    List<ClassifiedTx> items,
    Map<String, Account> accounts,
    String empty, {
    String? footer,
  }) {
    final own = items.where((t) => !t.isIgnored);
    final ignored = round2(sumOf(items.where((t) => t.isIgnored), (t) => t.value));
    return ItemsSection(
      header:
          '$title · ${own.length} · ${brl(round2(sumOf(own, (t) => t.value)))}'
          '${ignored != 0 ? ' (+ ${brl(ignored)} em "Não contar")' : ''}',
      footer: footer,
      items: items,
      accounts: accounts,
      empty: empty,
    );
  }

  Future<void> _editSalary(BuildContext context, WidgetRef ref) async {
    final current = ref.read(salaryProvider).value;
    final value = await showDialog<_SalaryInput>(
      context: context,
      builder: (_) => _SalaryDialog(initial: current),
    );
    if (value != null) await ref.read(salaryProvider.notifier).save(value.amount);
  }
}

class _SalaryInput {
  const _SalaryInput(this.amount);

  final double? amount;
}

class _SalaryDialog extends StatefulWidget {
  const _SalaryDialog({this.initial});

  final double? initial;

  @override
  State<_SalaryDialog> createState() => _SalaryDialogState();
}

class _SalaryDialogState extends State<_SalaryDialog> {
  late final _ctrl = TextEditingController(
    text: widget.initial == null ? '' : brl(widget.initial!).replaceFirst('R\$ ', ''),
  );
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return Navigator.of(context).pop(const _SalaryInput(null));
    final v = parseBrl(text);
    if (v == null) return setState(() => _error = 'Digite um valor, ex.: 5.000,00');
    Navigator.of(context).pop(_SalaryInput(v));
  }

  @override
  Widget build(BuildContext context) => AppAlert(
    title: 'Salário líquido mensal',
    message: 'Vale para todos os meses até você mudar. Deixe em branco para apagar.',
    content: TextField(
      key: const Key('salaryField'),
      controller: _ctrl,
      autofocus: true,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(fontFeatures: tabular),
      decoration: InputDecoration(prefixText: 'R\$ ', hintText: '5.000,00', errorText: _error),
      onSubmitted: (_) => _save(),
    ),
    actions: [
      TextButton(
        style: grayButton(context),
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _save, child: const Text('Salvar')),
    ],
  );
}
