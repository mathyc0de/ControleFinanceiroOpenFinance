import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/sync.dart';
import '../providers.dart';

/// "04/12/2026 18:30" no horário do aparelho.
String shortDateTime(DateTime d) {
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(l.day)}/${two(l.month)}/${l.year} ${two(l.hour)}:${two(l.minute)}';
}

(IconData, Color) syncStatusIcon(BuildContext context, SyncStatus status) => switch (status) {
  SyncStatus.ok => (Icons.check_circle, Colors.green.shade700),
  SyncStatus.partial => (Icons.warning_amber, Colors.orange.shade800),
  SyncStatus.error => (Icons.error, Theme.of(context).colorScheme.error),
};

/// Resultado de uma execução do sync: resumo, quando e os avisos.
class SyncResultCard extends StatelessWidget {
  const SyncResultCard({super.key, required this.result});

  final SyncResult result;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = syncStatusIcon(context, result.status);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              leading: Icon(icon, color: color),
              title: Text(result.summary),
              subtitle: Text(shortDateTime(result.finishedAt)),
            ),
            for (final e in result.errors)
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text('• $e')),
          ],
        ),
      ),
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
      appBar: AppBar(title: const Text('Log de sincronização')),
      body: switch (logs) {
        AsyncData(value: final l) when l.isEmpty => const Center(child: Text('Nenhuma sincronização ainda.')),
        AsyncData(value: final l) => ListView(
          padding: const EdgeInsets.all(16),
          children: [for (final r in l) SyncResultCard(result: r)],
        ),
        AsyncError(:final error) => Center(child: Text('Erro ao ler o log: $error')),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
