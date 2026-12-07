import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/domain.dart';
import '../../ui/design.dart';
import '../transactions/ledger_providers.dart';
import 'recurring_form_page.dart';

/// Lista das cobranças recorrentes (#16), com criar, editar e apagar.
class RecurringsPage extends ConsumerWidget {
  const RecurringsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(localDataProvider);
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recorrentes'),
        actions: [
          IconButton(
            tooltip: 'Nova recorrente',
            icon: const Icon(Icons.add_rounded, size: 22),
            style: IconButton.styleFrom(backgroundColor: c.fillSecondary, fixedSize: const Size(36, 36)),
            onPressed: () => openRecurringForm(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: switch (data) {
        AsyncData(value: final d) when d.recurrings.isEmpty => ListView(
          padding: const EdgeInsets.fromLTRB(32, 48, 32, 32),
          children: [
            const Center(child: IconTile(Icons.event_repeat_rounded)),
            const SizedBox(height: 16),
            Text(
              'Nenhuma recorrente ainda.\n\n'
              'Uma recorrente (assinatura, aluguel, plano) entra prevista na fatura aberta do cartão '
              'ou no mês da conta até a cobrança real chegar; aí vale o valor real.\n\n'
              'Crie uma aqui ou toque numa transação e escolha "Marcar como recorrente".',
              textAlign: TextAlign.center,
              style: AppText.subheadline.copyWith(color: c.labelSecondary),
            ),
            const SizedBox(height: 24),
            Center(
              child: OutlinedButton.icon(
                onPressed: () => openRecurringForm(context),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('Nova recorrente'),
              ),
            ),
          ],
        ),
        AsyncData(value: final d) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            Section(
              footer: 'A cobrança real substitui a prevista quando chega.',
              children: [
                for (final r in d.recurrings)
                  ListTile(
                    key: Key('recurring-${r.id}'),
                    leading: IconTile(r.isCard ? Icons.credit_card_rounded : Icons.account_balance_rounded),
                    title: Text(r.name),
                    subtitle: Text(
                      '${d.accounts[r.accountId] == null ? 'conta removida' : accountLabel(r.accountType, d.accounts[r.accountId]!.name)}'
                      ' · reconhece "${r.matchText}"',
                    ),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [Text(brl(r.amount)), const Chevron()]),
                    onTap: () => openRecurringForm(context, editing: r),
                  ),
              ],
            ),
          ],
        ),
        AsyncError(:final error) => Center(child: Text('Erro ao ler os dados: $error')),
        _ => const Center(child: Spinner()),
      },
    );
  }
}
