/// Peças comuns às telas do app.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/connection_check.dart';
import '../data/sync.dart';
import '../domain/domain.dart';
import '../providers.dart';
import 'recurring_page.dart';
import 'sync_log_page.dart';

/// "13/12" a partir de 'YYYY-MM-DD' (vazio se não houver data).
String shortDate(String d) => d.length >= 10 ? '${d.substring(8, 10)}/${d.substring(5, 7)}' : '';

/// Lista de uma aba: puxar para atualizar sincroniza; no topo, a linha do último sync.
class TabList extends ConsumerWidget {
  const TabList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) => RefreshIndicator(
    onRefresh: () => ref.read(syncControllerProvider.notifier).sync(),
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [const SyncStatusLine(), const SyncWarnings(), ...children],
    ),
  );
}

/// Conteúdo de uma aba enquanto carrega, sem dados ou com erro.
List<Widget> asyncPlaceholder(AsyncValue<Object?> value) => switch (value) {
  AsyncError(:final error) => [Text('Erro ao ler os dados: $error')],
  AsyncData() => [
    const Card(
      child: ListTile(
        leading: Icon(Icons.inbox),
        title: Text('Sem transações ainda.'),
        subtitle: Text('Puxe a tela para baixo para sincronizar com a Pluggy.'),
      ),
    ),
  ],
  _ => [
    const Padding(
      padding: EdgeInsets.all(32),
      child: Center(child: CircularProgressIndicator()),
    ),
  ],
};

/// "Atualizado em 04/12/2026 18:30 · 1 aviso"; toque abre o log.
class SyncStatusLine extends ConsumerWidget {
  const SyncStatusLine({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncing = ref.watch(syncControllerProvider);
    final last = ref.watch(lastSyncProvider).value;
    final small = Theme.of(context).textTheme.bodySmall;
    if (last == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(syncing ? 'Sincronizando pela primeira vez…' : 'Ainda não sincronizado.', style: small),
      );
    }
    final (icon, color) = syncStatusIcon(context, last.status);
    final n = last.errors.length;
    final notes = n == 0 ? '' : ' · $n aviso${n > 1 ? 's' : ''}';
    return InkWell(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SyncLogPage())),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${last.status == SyncStatus.error ? 'Falhou' : 'Atualizado'} em '
                '${shortDateTime(last.finishedAt)}$notes',
                style: small,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Avisos da última sincronização (bancos sem dados, consentimento vencido, falhas),
/// visíveis no topo de cada aba até a próxima sincronização sem avisos.
class SyncWarnings extends ConsumerWidget {
  const SyncWarnings({super.key, this.max = 3});

  final int max;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final last = ref.watch(lastSyncProvider).value;
    if (last == null || last.errors.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final failed = last.status == SyncStatus.error;
    final extra = last.errors.length - max;
    return Card(
      key: const Key('syncWarnings'),
      color: failed ? scheme.errorContainer : Colors.orange.shade50,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  failed ? Icons.error_outline : Icons.warning_amber,
                  color: failed ? scheme.error : Colors.orange.shade900,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    failed ? 'A sincronização falhou' : 'Avisos da última sincronização',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final e in last.errors.take(max))
              Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('• $e')),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () =>
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SyncLogPage())),
                child: Text(extra > 0 ? 'Ver todos (${last.errors.length})' : 'Ver log'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

/// Linha "rótulo ........ valor", com ação opcional à direita.
class AmountRow extends StatelessWidget {
  const AmountRow({
    super.key,
    required this.label,
    required this.value,
    this.trailing,
    this.valueKey,
    this.bold = false,
    this.note,
  });

  final String label;
  final String value;
  final Widget? trailing;
  final Key? valueKey;
  final bool bold;

  /// Texto menor abaixo do rótulo (ex.: de onde vem a estimativa).
  final String? note;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final weight = bold ? const TextStyle(fontWeight: FontWeight.bold) : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: weight),
                if (note != null && note!.isNotEmpty) Text(note!, style: text.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(value, key: valueKey, style: text.titleMedium?.merge(weight)),
          ?trailing,
        ],
      ),
    );
  }
}

/// Um gasto lançado. "Não contar" aparece riscado e fora dos totais; o toque abre a
/// folha para marcar ou desmarcar.
class ItemTile extends StatelessWidget {
  const ItemTile(this.t, this.account, {super.key});

  final ClassifiedTx t;
  final Account? account;

  @override
  Widget build(BuildContext context) {
    final strike = t.isIgnored ? const TextStyle(decoration: TextDecoration.lineThrough) : null;
    final parts = [
      shortDate(t.localDate),
      accountLabel(t.accountType, account?.name ?? ''),
      ?installmentLabel(t),
      t.categoryPt,
      if (t.status == 'PENDING') 'pendente',
      if (t.tx.isProjected) 'prevista: o banco ainda não mandou',
      if (t.isIgnored) 'não conta',
    ];
    return ListTile(
      key: Key('item-${t.id}'),
      dense: true,
      title: Text(
        t.description,
        style: t.tx.isProjected ? (strike ?? const TextStyle()).copyWith(fontStyle: FontStyle.italic) : strike,
      ),
      subtitle: Text(parts.join(' · ')),
      trailing: Text(brl(t.value), style: strike),
      onTap: () => showModalBottomSheet<void>(context: context, builder: (_) => IgnoreSheet(t)),
    );
  }
}

/// "parcela 2/10" (null se não for parcelada).
String? installmentLabel(ClassifiedTx t) {
  final n = t.tx.installmentNumber;
  return n != null && t.isInstallment ? 'parcela $n/${t.tx.totalInstallments ?? '?'}' : null;
}

/// Folha de um item: o interruptor "Não contar" e a que ele se aplica.
class IgnoreSheet extends ConsumerWidget {
  const IgnoreSheet(this.t, {super.key});

  final ClassifiedTx t;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recurring = ref.watch(localDataProvider).value?.recurringOf(t);
    final scope = t.isInstallment
        ? 'Vale para todas as parcelas desta compra, nas faturas atuais e futuras.'
        : 'Vale só para este item.';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(t.description, style: Theme.of(context).textTheme.titleMedium),
              subtitle: Text([shortDate(t.localDate), ?installmentLabel(t), t.categoryPt].join(' · ')),
              trailing: Text(brl(t.value), style: Theme.of(context).textTheme.titleMedium),
            ),
            SwitchListTile(
              key: const Key('ignoreSwitch'),
              title: const Text('Não contar'),
              subtitle: Text(
                'Tira dos gastos do mês, das faturas, do resumo e do orçamento; continua na lista, riscado. '
                '$scope',
              ),
              value: t.isIgnored,
              onChanged: (v) async {
                await ref.read(markActionsProvider).setIgnored(t, v);
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
            if (recurring != null)
              ListTile(
                key: const Key('openRecurring'),
                leading: const Icon(Icons.repeat),
                title: Text('Recorrente: ${recurring.name}'),
                subtitle: Text('prevista com ${brl(recurring.amount)}; esta é a cobrança real'),
                onTap: () {
                  Navigator.of(context).pop();
                  openRecurringForm(context, editing: recurring);
                },
              )
            else
              ListTile(
                key: const Key('markRecurring'),
                leading: const Icon(Icons.repeat),
                title: const Text('Marcar como recorrente'),
                subtitle: const Text('Fica prevista nos próximos ciclos até a cobrança real chegar.'),
                onTap: () {
                  Navigator.of(context).pop();
                  openRecurringForm(context, from: t);
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Lista de itens num card (ou um aviso se estiver vazia).
class ItemsCard extends StatelessWidget {
  const ItemsCard({super.key, required this.items, required this.accounts, required this.empty});

  final List<ClassifiedTx> items;
  final Map<String, Account> accounts;
  final String empty;

  @override
  Widget build(BuildContext context) => Card(
    child: items.isEmpty
        ? ListTile(title: Text(empty))
        : Column(children: [for (final t in items) ItemTile(t, accounts[t.accountId])]),
  );
}

/// Recorrentes previstas (a cobrança real ainda não chegou), num card à parte.
class PredictedCard extends StatelessWidget {
  const PredictedCard({super.key, required this.predicted, required this.accounts});

  final List<Recurring> predicted;
  final Map<String, Account> accounts;

  @override
  Widget build(BuildContext context) {
    const italic = TextStyle(fontStyle: FontStyle.italic);
    return Card(
      child: Column(
        children: [
          for (final r in predicted)
            ListTile(
              key: Key('predicted-${r.id}'),
              dense: true,
              leading: const Icon(Icons.repeat, size: 20),
              title: Text(r.name, style: italic),
              subtitle: Text('prevista · ${accountLabel(r.accountType, accounts[r.accountId]?.name ?? '')}'),
              trailing: Text(brl(r.amount), style: italic),
              onTap: () => openRecurringForm(context, editing: r),
            ),
        ],
      ),
    );
  }
}
