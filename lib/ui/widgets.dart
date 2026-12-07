/// Peças comuns às telas do app.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/connection_check.dart';
import '../data/sync.dart';
import '../domain/domain.dart';
import '../providers.dart';
import 'design.dart';
import 'recurring_page.dart';
import 'sync_log_page.dart';

/// "13/12" a partir de 'YYYY-MM-DD' (vazio se não houver data).
String shortDate(String d) => d.length >= 10 ? '${d.substring(8, 10)}/${d.substring(5, 7)}' : '';

/// "dezembro de 2026" a partir de 'YYYY-MM'.
String longMonthLabel(String month) {
  const names = [
    'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', //
    'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
  ];
  return '${names[int.parse(month.substring(5, 7)) - 1]} de ${month.substring(0, 4)}';
}

/// Lista de uma aba: título grande, a linha do último sync e os avisos no topo;
/// puxar para baixo sincroniza. Rola por baixo da barra de cima e da de abas.
class TabList extends ConsumerWidget {
  const TabList({super.key, required this.title, this.subtitle, required this.children});

  final String title;
  final Widget? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pad = MediaQuery.paddingOf(context);
    return RefreshIndicator(
      edgeOffset: pad.top,
      onRefresh: () => ref.read(syncControllerProvider.notifier).sync(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, pad.top, 16, pad.bottom + 24),
        children: [
          LargeTitle(title, subtitle: subtitle),
          const SyncStatusLine(),
          const SyncWarnings(),
          ...children,
        ],
      ),
    );
  }
}

/// O valor a mostrar numa aba: enquanto recarrega (ex.: depois de marcar "Não contar"),
/// continua o anterior, para a lista não virar um indicador e voltar ao topo; com erro, nada.
T? shownValue<T>(AsyncValue<T> value) => value is AsyncError ? null : value.value;

/// Conteúdo de uma aba enquanto carrega, sem dados ou com erro.
List<Widget> asyncPlaceholder(AsyncValue<Object?> value) => switch (value) {
  AsyncError(:final error) => [
    Section(
      children: [
        ListTile(
          leading: const IconTile(Icons.error_outline_rounded, tone: Tone.negative),
          title: Text('Erro ao ler os dados: $error'),
        ),
      ],
    ),
  ],
  AsyncData() => [
    const Section(
      children: [
        ListTile(
          leading: IconTile(Icons.inbox_rounded, tone: Tone.gray),
          title: Text('Sem transações ainda.'),
          subtitle: Text('Puxe a tela para baixo para sincronizar com a Pluggy.'),
        ),
      ],
    ),
  ],
  _ => [
    const Padding(
      padding: EdgeInsets.all(32),
      child: Center(child: Spinner()),
    ),
  ],
};

void openSyncLog(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SyncLogPage()));

/// "Atualizado em 04/12/2026 18:30 · 1 aviso", centrado; o toque abre o log.
class SyncStatusLine extends ConsumerWidget {
  const SyncStatusLine({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncing = ref.watch(syncControllerProvider);
    final last = ref.watch(lastSyncProvider).value;
    final c = context.colors;
    final small = AppText.footnote.copyWith(color: c.labelSecondary);
    if (last == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          syncing ? 'Sincronizando pela primeira vez…' : 'Ainda não sincronizado.',
          style: small,
          textAlign: TextAlign.center,
        ),
      );
    }
    final (icon, color) = syncStatusIcon(context, last.status);
    final n = last.errors.length;
    final notes = n == 0 ? '' : ' · $n aviso${n > 1 ? 's' : ''}';
    return Center(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => openSyncLog(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 15),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  '${last.status == SyncStatus.error ? 'Falhou' : 'Atualizado'} em '
                  '${shortDateTime(last.finishedAt)}$notes',
                  style: small.copyWith(fontFeatures: tabular),
                ),
              ),
            ],
          ),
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
    final failed = last.status == SyncStatus.error;
    final extra = last.errors.length - max;
    return NoticeBanner(
      key: const Key('syncWarnings'),
      negative: failed,
      icon: failed ? Icons.error_rounded : Icons.warning_rounded,
      title: failed ? 'A sincronização falhou' : 'Avisos da última sincronização',
      children: [
        for (final e in last.errors.take(max)) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('• $e')),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => openSyncLog(context),
            child: Text(extra > 0 ? 'Ver todos (${last.errors.length})' : 'Ver log'),
          ),
        ),
      ],
    );
  }
}

/// Linha "rótulo ........ valor" dentro de uma seção, com ação opcional à direita.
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
    final c = context.colors;
    final weight = bold ? FontWeight.w600 : FontWeight.w400;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, trailing == null ? 11 : 4, trailing == null ? 16 : 4, trailing == null ? 11 : 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppText.body.copyWith(color: c.label, fontWeight: weight),
                ),
                if (note != null && note!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(note!, style: AppText.footnote.copyWith(color: c.labelSecondary)),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            key: valueKey,
            style: AppText.body.copyWith(color: c.label, fontWeight: weight, fontFeatures: tabular),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Um gasto lançado. "Não contar" aparece riscado e fora dos totais; o toque abre a
/// folha para marcar ou desmarcar. Os estados são selos, não palavras na linha.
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
    final meta = [
      shortDate(t.localDate),
      accountLabel(t.accountType, account?.name ?? ''),
      ?installmentLabel(t),
      t.categoryPt,
    ].where((s) => s.isNotEmpty).join(' · ');
    return ListTile(
      key: Key('item-${t.id}'),
      title: Text(t.description, style: strike),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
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
      trailing: Text(brl(t.value), style: strike),
      onTap: () => showModalBottomSheet<void>(context: context, useSafeArea: true, builder: (_) => IgnoreSheet(t)),
    );
  }
}

/// "parcela 2/10" (null se não for parcelada).
String? installmentLabel(ClassifiedTx t) {
  final n = t.tx.installmentNumber;
  return n != null && t.isInstallment ? 'parcela $n/${t.tx.totalInstallments ?? '?'}' : null;
}

/// Folha de um item: o interruptor "Não contar" e a recorrente.
class IgnoreSheet extends ConsumerWidget {
  const IgnoreSheet(this.t, {super.key});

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
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.description, style: AppText.title3.copyWith(color: c.label)),
                        const SizedBox(height: 2),
                        Text(
                          [shortDate(t.localDate), ?installmentLabel(t), t.categoryPt].join(' · '),
                          style: AppText.subheadline.copyWith(color: c.labelSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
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
                    await ref.read(markActionsProvider).setIgnored(t, v);
                    if (context.mounted) Navigator.of(context).pop();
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
