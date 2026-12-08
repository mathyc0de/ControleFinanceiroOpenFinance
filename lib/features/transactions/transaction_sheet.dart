import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/report.dart';
import '../../domain/domain.dart';
import '../../ui/design.dart';
import '../../ui/format.dart';
import '../recurring/recurring_form_page.dart';
import 'ledger_providers.dart';

/// Folha de um item: o interruptor "Não contar" e a recorrente.
class TransactionSheet extends ConsumerWidget {
  const TransactionSheet(this.t, {super.key});

  final ClassifiedTx t;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final recurring = ref.watch(localDataProvider).value?.recurringOf(t);
    final scope = t.isInstallment
        ? 'Vale para todas as parcelas desta compra, nas faturas atuais e futuras.'
        : 'Vale só para este item.';
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpace.lg, 0, AppSpace.lg, AppSpace.sm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.description, style: AppText.title3.copyWith(color: c.label)),
                        const SizedBox(height: AppSpace.xxs),
                        Text(
                          [shortDate(t.localDate), ?installmentLabel(t), t.categoryPt].join(' · '),
                          style: AppText.subheadline.copyWith(color: c.labelSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Text(
                    brl(t.value),
                    style: AppText.title3.copyWith(color: c.label, fontFeatures: tabular),
                  ),
                ],
              ),
            ),
            Section(
              footer:
                  'Tira dos gastos do mês, das faturas e do resumo; continua na lista, riscado. '
                  '$scope',
              children: [
                ToggleRow(
                  key: const Key('ignoreSwitch'),
                  icon: Icons.remove_circle_outline_rounded,
                  tone: Tone.warning,
                  title: 'Não contar',
                  value: t.isIgnored,
                  onChanged: (v) async {
                    // a folha fecha de qualquer jeito; um erro do banco aparece na tela de baixo
                    final messenger = ScaffoldMessenger.of(context);
                    final actions = ref.read(marksActionsProvider);
                    String? error;
                    try {
                      await actions.setIgnored(t, v);
                    } on Object catch (e, st) {
                      reportError('não contar', e, st);
                      error = 'Não foi possível salvar a marcação. Tente de novo.';
                    }
                    if (context.mounted) Navigator.of(context).pop();
                    if (error != null) {
                      messenger.showSnackBar(SnackBar(content: Text(error)));
                    } else {
                      showUndoSnackBar(
                        messenger,
                        v ? '"${t.description}" não conta mais nos totais.' : '"${t.description}" volta a contar.',
                        () => actions.setIgnored(t, !v),
                      );
                    }
                  },
                ),
              ],
            ),
            Section(
              children: [
                if (recurring != null)
                  ListTile(
                    key: const Key('openRecurring'),
                    leading: const IconTile(Icons.event_repeat_rounded),
                    title: Text('Recorrente: ${recurring.name}'),
                    subtitle: Text('prevista com ${brl(recurring.amount)}; esta é a cobrança real'),
                    trailing: const Chevron(),
                    onTap: () {
                      Navigator.of(context).pop();
                      unawaited(openRecurringForm(context, editing: recurring));
                    },
                  )
                else
                  ListTile(
                    key: const Key('markRecurring'),
                    leading: const IconTile(Icons.event_repeat_rounded),
                    title: const Text('Marcar como recorrente'),
                    subtitle: const Text('Fica prevista nos próximos ciclos até a cobrança real chegar.'),
                    trailing: const Chevron(),
                    onTap: () {
                      Navigator.of(context).pop();
                      unawaited(openRecurringForm(context, from: t));
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
