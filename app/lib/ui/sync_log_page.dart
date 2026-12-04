import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';
import 'home_page.dart';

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
