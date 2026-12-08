import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/domain.dart';
import '../../ui/design.dart';
import '../../ui/format.dart';
import 'sync_providers.dart';

(IconData, Color) syncStatusIcon(BuildContext context, SyncStatus status) => switch (status) {
  SyncStatus.ok => (Icons.check_circle_rounded, context.colors.positive),
  SyncStatus.partial => (Icons.warning_rounded, context.colors.warning),
  SyncStatus.error => (Icons.error_rounded, context.colors.negative),
};

/// Resultado de uma execução do sync: resumo, quando e os avisos.
class SyncResultCard extends StatelessWidget {
  const SyncResultCard({super.key, required this.result});

  final SyncResult result;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tone = switch (result.status) {
      SyncStatus.ok => Tone.positive,
      SyncStatus.partial => Tone.warning,
      SyncStatus.error => Tone.negative,
    };
    final (icon, _) = syncStatusIcon(context, result.status);
    return Section(
      separated: false,
      children: [
        ListTile(
          leading: IconTile(icon, tone: tone),
          title: Text(result.summary),
          subtitle: Text(shortDateTime(result.finishedAt), style: const TextStyle(fontFeatures: tabular)),
        ),
        for (final e in result.errors)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.lg + 30 + AppSpace.md, 0, AppSpace.lg, AppSpace.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('• ${withoutTechnicalDetail(e)}', style: AppText.subheadline.copyWith(color: c.label)),
                if (e.length > withoutTechnicalDetail(e).length)
                  Text(
                    e.substring(withoutTechnicalDetail(e).length + 2, e.length - 1),
                    style: AppText.footnote.copyWith(color: c.labelSecondary),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// As últimas execuções do sync, da mais recente para a mais antiga.
class SyncLogPage extends ConsumerWidget {
  const SyncLogPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logs = ref.watch(syncLogsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Histórico de sincronização')),
      body: switch (logs) {
        AsyncData(value: final l) when l.isEmpty => const Center(child: Text('Nenhuma sincronização ainda.')),
        AsyncData(value: final l) => ListView(
          padding: const EdgeInsets.fromLTRB(AppSpace.lg, 0, AppSpace.lg, AppSpace.xxxl),
          children: [for (final r in l) SyncResultCard(result: r)],
        ),
        AsyncError() => const Center(child: Text('Não foi possível ler o histórico. Feche e abra o app de novo.')),
        _ => const Center(child: Spinner()),
      },
    );
  }
}
