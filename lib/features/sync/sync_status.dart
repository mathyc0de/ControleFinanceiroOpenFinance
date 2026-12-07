/// A linha do último sync e os avisos dele, no topo de cada aba.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/domain.dart';
import '../../ui/design.dart';
import '../../ui/format.dart';
import 'sync_log_page.dart';
import 'sync_providers.dart';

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
    final notes = n == 0 ? '' : ' · ${plural(n, 'aviso', 'avisos')}';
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
