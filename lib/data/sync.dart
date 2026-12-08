/// Sincronização com a Pluggy: busca contas, transações e faturas e grava no banco local.
///
/// - Um banco ou uma conta com erro não derruba os outros; o que falhou não é apagado
///   (o merge só remove pendentes das contas que sincronizaram agora).
/// - Um banco que saiu da configuração (`itemIds`) tem os dados apagados no próximo
///   sync que gravar alguma coisa; as marcações do usuário ficam.
/// - Avisos dos bancos (`itemWarnings`/`accountWarnings`) entram no resultado e no log.
/// - Toda execução vai para o log de sync, inclusive as que falham; `run` nunca lança:
///   um erro inesperado vira uma execução com erro.
library;

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../domain/domain.dart';
import 'credentials.dart';
import 'db.dart';
import 'pluggy_client.dart';

/// Erro de um banco/conta para o log: a mensagem da Pluggy (com o detalhe técnico, que
/// a tela esconde) ou, num dado inesperado, um aviso com a descrição do erro.
String _message(Object e) =>
    e is PluggyException ? e.forLog : withTechnicalDetail('algo deu errado ao ler estes dados', '$e');

class SyncService {
  SyncService(this.db, this.clientFactory, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final AppDatabase db;
  final PluggyClient Function(Credentials) clientFactory;
  final DateTime Function() _now;

  Future<SyncResult>? _running;

  /// Uma execução por vez: chamar de novo enquanto roda devolve a mesma. Não lança: um
  /// erro inesperado (fora do que cada banco já trata) vira uma execução com erro no log.
  Future<SyncResult> run(Credentials creds) => _running ??= _guarded(creds).whenComplete(() => _running = null);

  Future<SyncResult> _guarded(Credentials creds) async {
    final started = _now();
    try {
      return await _run(creds, started);
    } on Object catch (e, st) {
      _report(e, st);
      final errors = [withTechnicalDetail('Algo deu errado na sincronização. Tente de novo.', '$e')];
      try {
        return await _finish(started, SyncStatus.error, errors, 0, 0, const {});
      } on Object catch (e2, st2) {
        // nem o log pôde ser gravado: a tela ainda recebe o erro
        _report(e2, st2);
        return SyncResult(
          status: SyncStatus.error,
          startedAt: started,
          finishedAt: _now(),
          errors: [...errors, withTechnicalDetail('Não foi possível gravar o log de sincronização.', '$e2')],
        );
      }
    }
  }

  static void _report(Object e, StackTrace st) {
    if (kDebugMode) debugPrint('sync: $e\n$st');
  }

  Future<SyncResult> _run(Credentials creds, DateTime started) async {
    final client = clientFactory(creds);
    try {
      try {
        await client.authenticate(); // credencial errada: falha logo, sem mexer nos dados
      } on PluggyException catch (e) {
        return await _finish(started, SyncStatus.error, [e.forLog], 0, 0, const {});
      }
      final errors = <String>[];
      final items = <String, Map<String, Object?>>{};
      final fetched = <Tx>[];
      final accounts = <Account>[];
      final bills = <Bill>[];
      final synced = <String>{};
      var txCount = 0;
      final nowUtc = started.toUtc();

      for (final itemId in creds.itemIds) {
        var label = bankLabel(itemId, null, const []);
        try {
          final item = await client.item(itemId);
          final accs = await client.accounts(itemId);
          label = bankLabel(itemId, item, accs);
          for (final w in itemWarnings(item, accs.length, nowUtc)) {
            errors.add('$label: $w.');
          }
          items[itemId] = {
            'status': item.status,
            'lastUpdatedAt': item.lastUpdatedAt,
            'connector': item.connectorName,
            'label': label,
            'accounts': accs.length,
          };
          for (final a in accs) {
            // uma conta com erro não derruba as outras do mesmo banco
            try {
              List<Tx> txs;
              var complete = true;
              try {
                txs = await client.transactions(a);
              } on PluggyTruncatedException catch (e) {
                // grava o que veio, com aviso; sem a lista inteira, nenhuma pendente sai
                txs = e.partial;
                complete = false;
                errors.add('$label, ${accountLabel(a.type, a.name)}: ${e.forLog}');
              }
              for (final w in accountWarnings(a, txs.length)) {
                errors.add('$label, ${accountLabel(a.type, a.name)}: $w.');
              }
              if (a.isCard) {
                try {
                  final bs = await client.bills(a.id);
                  final invalid = bs.where((b) => !b.isValid).length;
                  if (invalid > 0) {
                    errors.add(
                      'Faturas do cartão ${a.name}: $invalid sem data de vencimento ou de fechamento '
                      '(ficaram de fora).',
                    );
                  }
                  bills.addAll(bs.where((b) => b.isValid));
                } on Object catch (e) {
                  errors.add('Faturas do cartão ${a.name}: ${_message(e)}');
                }
              }
              accounts.add(a);
              fetched.addAll(txs);
              if (complete) synced.add(a.id);
              txCount += txs.length;
            } on Object catch (e) {
              errors.add('$label, ${accountLabel(a.type, a.name)}: ${_message(e)}');
            }
          }
        } on Object catch (e) {
          errors.add('$label: ${_message(e)}');
        }
      }

      var status = errors.isEmpty
          ? SyncStatus.ok
          : accounts.isNotEmpty
          ? SyncStatus.partial
          : SyncStatus.error;
      if (accounts.isNotEmpty) {
        // um dado inesperado na gravação não pode escapar sem log: a execução vira erro
        try {
          // bancos que saíram da configuração deixam de contar: as contas, transações e
          // faturas deles saem (só aqui, com um sync que gravou dados)
          final removed = {
            for (final a in await db.allAccounts())
              if (!creds.itemIds.contains(a.itemId) && !synced.contains(a.id)) a.id,
          };
          await db.replaceSyncedData(
            accounts: accounts,
            transactions: [
              for (final t in mergeTransactions(await db.allTransactions(), fetched, synced))
                if (!removed.contains(t.accountId)) t,
            ],
            bills: [
              for (final b in mergeBills(await db.allBills(), bills))
                if (!removed.contains(b.accountId)) b,
            ],
            removedAccountIds: removed,
          );
        } on Object catch (e) {
          errors.add(withTechnicalDetail('Não foi possível gravar os dados no aparelho.', '$e'));
          status = SyncStatus.error;
        }
      }
      return await _finish(started, status, errors, txCount, accounts.length, items);
    } finally {
      client.close();
    }
  }

  Future<SyncResult> _finish(
    DateTime started,
    SyncStatus status,
    List<String> errors,
    int transactions,
    int accounts,
    Map<String, Object?> items,
  ) async {
    final result = SyncResult(
      status: status,
      startedAt: started,
      finishedAt: _now(),
      errors: errors,
      transactions: transactions,
      accounts: accounts,
    );
    await db.addSyncLog(result, items: items);
    return result;
  }
}
