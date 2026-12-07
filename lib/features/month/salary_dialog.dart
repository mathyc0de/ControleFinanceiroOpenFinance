import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/report.dart';
import '../../domain/domain.dart';
import '../../ui/design.dart';
import '../../ui/format.dart';
import 'month_providers.dart';

/// Abre o diálogo do salário e salva o que for digitado (em branco apaga).
Future<void> editSalary(BuildContext context, WidgetRef ref) async {
  final current = ref.read(salaryProvider).value;
  final value = await showDialog<_SalaryInput>(
    context: context,
    builder: (_) => _SalaryDialog(initial: current),
  );
  if (value == null) return;
  try {
    await ref.read(salaryProvider.notifier).save(value.amount);
  } on Object catch (e, st) {
    reportError('salário', e, st);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Não foi possível salvar o salário. Tente de novo.')));
    }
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
  late final _ctrl = TextEditingController(text: widget.initial == null ? '' : plainAmount(widget.initial!));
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
