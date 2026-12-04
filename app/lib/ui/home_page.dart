import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/sync.dart';
import '../providers.dart';
import 'config_page.dart';
import 'sync_log_page.dart';

/// Tela inicial provisória: sincroniza ao abrir e com puxar para atualizar. As telas
/// Mês atual, Faturas e Resumo chegam nos próximos passos.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  Future<void> _sync() => ref.read(syncControllerProvider.notifier).sync();

  @override
  Widget build(BuildContext context) {
    final syncing = ref.watch(syncControllerProvider);
    final last = ref.watch(lastSyncProvider);
    final counts = ref.watch(localCountsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Controle Financeiro'),
        actions: [
          IconButton(
            tooltip: 'Log de sincronização',
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SyncLogPage())),
          ),
          IconButton(
            tooltip: 'Configurar Pluggy',
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ConfigPage())),
          ),
        ],
        bottom: syncing
            ? const PreferredSize(preferredSize: Size.fromHeight(4), child: LinearProgressIndicator())
            : null,
      ),
      body: RefreshIndicator(
        onRefresh: _sync,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            switch (last) {
              AsyncData(value: final r?) => SyncResultCard(result: r),
              AsyncData() => Card(
                child: ListTile(
                  leading: const Icon(Icons.sync),
                  title: Text(syncing ? 'Sincronizando pela primeira vez…' : 'Ainda não sincronizado.'),
                  subtitle: const Text('Puxe a tela para baixo para sincronizar.'),
                ),
              ),
              AsyncError(:final error) => Card(child: ListTile(title: Text('Erro ao ler o log: $error'))),
              _ => const SizedBox.shrink(),
            },
            if (counts case AsyncData(value: final c))
              Card(
                child: ListTile(
                  leading: const Icon(Icons.storage),
                  title: const Text('Guardado no aparelho'),
                  subtitle: Text('${c.transactions} transações · ${c.accounts} contas · ${c.bills} faturas'),
                ),
              ),
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text('As telas Mês atual, Faturas e Resumo chegam nos próximos passos.'),
            ),
          ],
        ),
      ),
    );
  }
}

/// "04/12/2026 18:30" no horário do aparelho.
String shortDateTime(DateTime d) {
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(l.day)}/${two(l.month)}/${l.year} ${two(l.hour)}:${two(l.minute)}';
}

/// Resultado de uma execução do sync: resumo, quando e os avisos.
class SyncResultCard extends StatelessWidget {
  const SyncResultCard({super.key, required this.result});

  final SyncResult result;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (icon, color) = switch (result.status) {
      SyncStatus.ok => (Icons.check_circle, Colors.green.shade700),
      SyncStatus.partial => (Icons.warning_amber, Colors.orange.shade800),
      SyncStatus.error => (Icons.error, scheme.error),
    };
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
