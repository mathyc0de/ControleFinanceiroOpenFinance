/// O sync com a Pluggy e o log das execuções.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/credentials.dart';
import '../../data/sync.dart';
import '../../domain/domain.dart';
import '../settings/credentials_providers.dart';
import '../transactions/ledger_providers.dart';

final syncServiceProvider = Provider<SyncService>(
  (ref) =>
      SyncService(ref.watch(databaseProvider), ref.watch(pluggyClientFactoryProvider), now: ref.watch(clockProvider)),
);

/// Última execução do log de sync (null: nunca sincronizou).
final lastSyncProvider = FutureProvider<SyncResult?>((ref) => ref.watch(databaseProvider).lastSync());

/// As últimas execuções do sync, da mais recente para a mais antiga.
final syncLogsProvider = FutureProvider<List<SyncResult>>((ref) => ref.watch(databaseProvider).syncHistory());

/// Dispara o sync e diz se há um em andamento.
final syncControllerProvider = NotifierProvider<SyncController, bool>(SyncController.new);

class SyncController extends Notifier<bool> {
  @override
  bool build() => false;

  /// Sincroniza com as credenciais salvas (sem credenciais, ou sem conseguir lê-las:
  /// não faz nada). Não lança: o SyncService transforma erros em execuções com erro.
  Future<SyncResult?> sync() async {
    final Credentials? creds;
    try {
      creds = await ref.read(credentialsProvider.future);
    } on Object {
      return null;
    }
    if (creds == null) return null;
    state = true;
    try {
      return await ref.read(syncServiceProvider).run(creds);
    } finally {
      ref.invalidate(lastSyncProvider);
      ref.invalidate(syncLogsProvider);
      ref.invalidate(localDataProvider);
      if (ref.mounted) state = false;
    }
  }
}
