/// Criar, alterar e apagar cobranças recorrentes (#16).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/domain.dart';
import '../transactions/ledger_providers.dart';

final recurringActionsProvider = Provider<RecurringActions>(RecurringActions.new);

class RecurringActions {
  RecurringActions(this._ref);

  final Ref _ref;

  /// Cria (id null) ou altera uma recorrente; devolve o id.
  Future<int> save({
    int? id,
    required String name,
    required double amount,
    required String accountId,
    required String matchText,
    String? sourceTxId,
  }) async {
    final db = _ref.read(databaseProvider);
    final int saved;
    if (id == null) {
      saved = await db.addRecurring(
        name: name,
        amount: amount,
        accountId: accountId,
        matchText: matchText,
        sourceTxId: sourceTxId,
      );
    } else {
      await db.updateRecurring(id, name: name, amount: amount, accountId: accountId, matchText: matchText);
      saved = id;
    }
    _ref.invalidate(localDataProvider);
    return saved;
  }

  /// Recria uma recorrente apagada (ou volta uma alterada ao que era).
  Future<int> restore(Recurring r, {bool asNew = false}) =>
      save(id: asNew ? null : r.id, name: r.name, amount: r.amount, accountId: r.accountId, matchText: r.matchText);

  Future<void> delete(int id) async {
    await _ref.read(databaseProvider).deleteRecurring(id);
    _ref.invalidate(localDataProvider);
  }
}
