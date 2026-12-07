import 'package:material_ui/material_ui.dart';

import '../../domain/domain.dart';
import '../../ui/design.dart';
import '../recurring/recurring_form_page.dart';
import 'item_tile.dart';

/// Seção com a lista de itens (ou um aviso se estiver vazia).
class ItemsSection extends StatelessWidget {
  const ItemsSection({
    super.key,
    required this.header,
    this.total,
    this.note,
    this.footer,
    required this.items,
    required this.accounts,
    required this.empty,
  });

  final String header;
  final String? total;
  final String? note;
  final String? footer;
  final List<ClassifiedTx> items;
  final Map<String, Account> accounts;
  final String empty;

  @override
  Widget build(BuildContext context) => Section(
    header: header,
    total: total,
    note: note,
    footer: footer,
    children: items.isEmpty ? [EmptyRow(empty)] : [for (final t in items) ItemTile(t, accounts[t.accountId])],
  );
}

/// Recorrentes previstas (a cobrança real ainda não chegou), numa seção à parte.
class PredictedSection extends StatelessWidget {
  const PredictedSection({super.key, required this.total, required this.predicted, required this.accounts});

  /// A soma das previstas.
  final double total;
  final List<Recurring> predicted;
  final Map<String, Account> accounts;

  @override
  Widget build(BuildContext context) => Section(
    header: 'Recorrentes previstas',
    total: brl(total),
    note: 'a cobrança real ainda não chegou',
    children: [
      for (final r in predicted)
        AmountTile(
          key: Key('predicted-${r.id}'),
          leading: const IconTile(Icons.event_repeat_rounded),
          title: r.name,
          subtitle: Padding(
            padding: const EdgeInsets.only(top: AppSpace.xxs),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Pill('Prevista', tone: Tone.accent),
                Text(accountLabel(r.accountType, accounts[r.accountId]?.name ?? '')),
              ],
            ),
          ),
          amount: brl(r.amount),
          onTap: () => openRecurringForm(context, editing: r),
        ),
    ],
  );
}
