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
    this.footer,
    required this.items,
    required this.accounts,
    required this.empty,
  });

  final String header;
  final String? footer;
  final List<ClassifiedTx> items;
  final Map<String, Account> accounts;
  final String empty;

  @override
  Widget build(BuildContext context) => Section(
    header: header,
    prominent: true,
    footer: footer,
    children: items.isEmpty
        ? [
            ListTile(
              title: Text(empty, style: TextStyle(color: context.colors.labelSecondary)),
            ),
          ]
        : [for (final t in items) ItemTile(t, accounts[t.accountId])],
  );
}

/// Recorrentes previstas (a cobrança real ainda não chegou), numa seção à parte.
class PredictedSection extends StatelessWidget {
  const PredictedSection({super.key, required this.header, required this.predicted, required this.accounts});

  final String header;
  final List<Recurring> predicted;
  final Map<String, Account> accounts;

  @override
  Widget build(BuildContext context) => Section(
    header: header,
    prominent: true,
    children: [
      for (final r in predicted)
        ListTile(
          key: Key('predicted-${r.id}'),
          leading: const IconTile(Icons.event_repeat_rounded),
          title: Text(r.name),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 2),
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
          trailing: Text(brl(r.amount)),
          onTap: () => openRecurringForm(context, editing: r),
        ),
    ],
  );
}
