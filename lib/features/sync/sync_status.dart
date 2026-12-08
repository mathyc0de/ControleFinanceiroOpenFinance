/// A linha do último sync e os avisos dele, no topo de cada aba.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/domain.dart';
import '../../ui/design.dart';
import '../../ui/format.dart';
import '../settings/config_page.dart';
import 'sync_log_page.dart';
import 'sync_providers.dart';

void openSyncLog(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SyncLogPage()));

void openCredentials(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ConfigPage()));

/// Botão "Revisar credenciais" (a Pluggy recusou o Client ID/Secret).
class ReviewCredentialsButton extends StatelessWidget {
  const ReviewCredentialsButton({super.key});

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    key: const Key('reviewCredentials'),
    onPressed: () => openCredentials(context),
    icon: const Icon(Icons.key_rounded),
    label: const Text('Revisar credenciais'),
  );
}

/// "Atualizado ontem às 18:30 · 1 aviso", alinhada à esquerda como o título; o toque abre
/// o log. Durante o sync, "Sincronizando…" com o indicador (e anúncio no leitor de tela).
/// Some quando não há o que dizer: a última sincronização foi hoje, sem falha nem avisos
/// (o histórico continua em Ajustes).
class SyncStatusLine extends ConsumerWidget {
  const SyncStatusLine({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncing = ref.watch(syncControllerProvider);
    final last = ref.watch(lastSyncProvider).value;
    final now = ref.watch(clockProvider)();
    final c = context.colors;
    final small = AppText.footnote.copyWith(color: c.labelSecondary, fontFeatures: tabular);
    Widget line(Widget icon, String text, {VoidCallback? onTap}) => Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: minTapTarget),
          child: Padding(
            padding: const EdgeInsets.only(right: AppSpace.sm),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                icon,
                const SizedBox(width: AppSpace.sm),
                Flexible(child: Text(text, style: small)),
              ],
            ),
          ),
        ),
      ),
    );
    if (syncing) {
      return Semantics(
        liveRegion: true,
        child: line(const Spinner(radius: 8), last == null ? 'Sincronizando pela primeira vez…' : 'Sincronizando…'),
      );
    }
    if (last == null) {
      return line(Icon(Icons.cloud_off_rounded, size: 16, color: c.labelSecondary), 'Ainda não sincronizado.');
    }
    // tudo certo e com dados de hoje: nada a dizer
    if (last.status != SyncStatus.error && last.errors.isEmpty && todayLocal(last.finishedAt) == todayLocal(now)) {
      return const SizedBox.shrink();
    }
    final (icon, color) = syncStatusIcon(context, last.status);
    final n = last.errors.length;
    final notes = n == 0 ? '' : ' · ${plural(n, 'aviso', 'avisos')}';
    return line(
      Icon(icon, color: color, size: 16),
      '${last.status == SyncStatus.error ? 'Falhou' : 'Atualizado'} ${relativeDateTime(last.finishedAt, now)}$notes',
      onTap: () => openSyncLog(context),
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
    // o detalhe técnico (rota, código HTTP) fica só no histórico
    return NoticeBanner(
      key: const Key('syncWarnings'),
      negative: failed,
      icon: failed ? Icons.error_rounded : Icons.warning_rounded,
      title: last.credentialsRefused
          ? 'A Pluggy não aceitou as credenciais'
          : failed
          ? 'A sincronização falhou'
          : 'Avisos da última sincronização',
      children: [
        for (final e in last.errors.take(max))
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.sm),
            child: Text('• ${withoutTechnicalDetail(e)}'),
          ),
        Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpace.sm,
          children: [
            TextButton(
              onPressed: () => openSyncLog(context),
              child: Text(extra > 0 ? 'Ver todos (${last.errors.length})' : 'Ver histórico'),
            ),
            if (last.credentialsRefused) const ReviewCredentialsButton(),
          ],
        ),
      ],
    );
  }
}
