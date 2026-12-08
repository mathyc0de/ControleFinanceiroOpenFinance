import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/design.dart';
import '../sync/sync_providers.dart';
import '../sync/sync_status.dart';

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
        padding: EdgeInsets.fromLTRB(AppSpace.lg, pad.top, AppSpace.lg, pad.bottom + AppSpace.xxl),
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
  AsyncError() => [
    const Section(
      children: [
        ListTile(
          leading: IconTile(Icons.error_outline_rounded, tone: Tone.negative),
          title: Text('Não foi possível ler os dados do aparelho.'),
          subtitle: Text('Feche e abra o app de novo.'),
        ),
      ],
    ),
  ],
  AsyncData() => [const _NoData()],
  _ => [
    const Padding(
      padding: EdgeInsets.all(AppSpace.xxxl),
      child: Center(child: Spinner()),
    ),
  ],
};

/// Sem transações: convida a sincronizar ou, se a Pluggy recusou as credenciais (puxar
/// não adiantaria), leva para revisá-las.
class _NoData extends ConsumerWidget {
  const _NoData();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final refused = ref.watch(lastSyncProvider).value?.credentialsRefused ?? false;
    return Section(
      children: [
        ListTile(
          leading: const IconTile(Icons.inbox_rounded, tone: Tone.gray),
          title: const Text('Sem transações ainda.'),
          subtitle: Text(
            refused
                ? 'A Pluggy recusou o Client ID ou o Client Secret; revise as credenciais para sincronizar.'
                : 'Puxe a tela para baixo para sincronizar com a Pluggy.',
          ),
        ),
        if (refused)
          const Padding(
            padding: EdgeInsets.fromLTRB(AppSpace.lg, 0, AppSpace.lg, AppSpace.lg),
            child: Align(alignment: Alignment.centerLeft, child: ReviewCredentialsButton()),
          ),
      ],
    );
  }
}
