/// Os dados do aparelho para as telas e as marcações do usuário nas listas.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/domain.dart';

/// Tudo o que o aparelho guarda, já classificado com as marcações do usuário.
final localDataProvider = FutureProvider<Ledger>((ref) async {
  final db = ref.watch(databaseProvider);
  final ignored = await db.ignoredKeys();
  final accounts = {for (final a in await db.allAccounts()) a.id: a};
  return Ledger(
    txs: classifyAll(await db.allTransactions(), ignoredKeys: ignored),
    bills: await db.allBills(),
    accounts: accounts,
    recurrings: await db.allRecurrings(accounts),
  );
});

/// Marcações do usuário nas listas.
final marksActionsProvider = Provider<MarksActions>(MarksActions.new);

class MarksActions {
  MarksActions(this._ref);

  final Ref _ref;

  /// "Não contar" (#15). A chave é o `itemKey`: a compra parcelada inteira ou só o item.
  /// Desmarcar apaga todas as marcações que valem para o item: numa parcela, a marcação
  /// pode ter sido feita em outra parcela da mesma compra, com outro valor.
  Future<void> setIgnored(ClassifiedTx t, bool ignored) async {
    final db = _ref.read(databaseProvider);
    if (ignored) {
      await db.setIgnored(t.key, true);
    } else {
      for (final k in {t.key, ...IgnoredMarks(await db.ignoredKeys()).of(t.tx)}) {
        await db.setIgnored(k, false);
      }
    }
    _ref.invalidate(localDataProvider);
  }
}
