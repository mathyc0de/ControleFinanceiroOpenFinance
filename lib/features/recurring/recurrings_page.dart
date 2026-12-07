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
          AppBarAction(
            tooltip: 'Nova recorrente',
            icon: Icons.add_rounded,
            onPressed: () => openRecurringForm(context),
          ),
          const SizedBox(width: AppSpace.xs),
        ],
      ),
      body: switch (data) {
        AsyncData(value: final d) when d.recurrings.isEmpty => ListView(
          padding: const EdgeInsets.fromLTRB(AppSpace.xxxl, AppSpace.xxxl + AppSpace.lg, AppSpace.xxxl, AppSpace.xxxl),
          children: [
            const Center(child: IconTile(Icons.event_repeat_rounded)),
            const SizedBox(height: AppSpace.lg),
            Text(
              'Nenhuma recorrente ainda.\n\n'
              'Uma recorrente (assinatura, aluguel, plano) entra prevista na fatura aberta do cartão '
              'ou no mês da conta até a cobrança real chegar; aí vale o valor real.\n\n'
              'Crie uma aqui ou toque numa transação e escolha "Marcar como recorrente".',
              textAlign: TextAlign.center,
              style: AppText.subheadline.copyWith(color: c.labelSecondary),
            ),
            const SizedBox(height: AppSpace.xxl),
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
          padding: const EdgeInsets.fromLTRB(AppSpace.lg, 0, AppSpace.lg, AppSpace.xxxl),
          children: [
            Section(
              footer: 'A cobrança real substitui a prevista quando chega.',
              children: [
                for (final r in d.recurrings)
                  AmountTile(
                    key: Key('recurring-${r.id}'),
                    leading: IconTile(r.isCard ? Icons.credit_card_rounded : Icons.account_balance_rounded),
                    title: r.name,
                    subtitle: Text(
                      '${d.accounts[r.accountId] == null ? 'conta removida' : accountLabel(r.accountType, d.accounts[r.accountId]!.name)}'
                      ' · reconhece "${r.matchText}"',
                    ),
                    amount: brl(r.amount),
                    trailing: const Chevron(),
                    onTap: () => openRecurringForm(context, editing: r),
                  ),
              ],
            ),
          ],
        ),
        AsyncError() => const Center(child: Text('Não foi possível ler os dados. Feche e abra o app de novo.')),
        _ => const Center(child: Spinner()),
      },
    );
  }
}
