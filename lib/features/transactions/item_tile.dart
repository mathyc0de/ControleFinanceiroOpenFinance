import 'package:material_ui/material_ui.dart';

import '../../domain/domain.dart';
import '../../ui/design.dart';
import '../../ui/format.dart';
import 'transaction_sheet.dart';

/// Um gasto lançado: "02/12 · Banco Exemplo · parcela 2/10". "Não contar" aparece riscado e
/// fora dos totais; o toque abre a folha para marcar ou desmarcar. Os estados são selos,
/// não palavras na linha.
class ItemTile extends StatelessWidget {
  const ItemTile(this.t, this.account, {super.key});

  final ClassifiedTx t;
  final Account? account;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strike = t.isIgnored
        ? TextStyle(decoration: TextDecoration.lineThrough, color: c.labelSecondary, decorationColor: c.labelSecondary)
        : null;
    // cada lista já é só de cartão ou só de conta: o nome basta; a categoria fica na folha
    final meta = [
      shortDate(t.localDate),
      accountName(account?.name ?? ''),
      ?installmentLabel(t),
    ].where((s) => s.isNotEmpty).join(' · ');
    return AmountTile(
      key: Key('item-${t.id}'),
      title: t.description,
      titleStyle: strike,
      subtitle: Padding(
        padding: const EdgeInsets.only(top: AppSpace.xxs),
        child: Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(meta),
            if (t.status == 'PENDING') const Pill('Pendente'),
            if (t.tx.isProjected) const Pill('Prevista', tone: Tone.accent),
            if (t.isIgnored) const Pill('Não conta', tone: Tone.warning),
          ],
        ),
      ),
      amount: brl(t.value),
      amountStyle: strike,
      onTap: () => showModalBottomSheet<void>(context: context, useSafeArea: true, builder: (_) => TransactionSheet(t)),
    );
  }
}
