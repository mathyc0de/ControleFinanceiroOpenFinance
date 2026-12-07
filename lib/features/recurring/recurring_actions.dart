/// Criar, alterar e apagar cobranças recorrentes (#16).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../transactions/ledger_providers.dart';

final recurringActionsProvider = Provider<RecurringActions>(RecurringActions.new);

class RecurringActions {
  RecurringActions(this._ref);

  final Ref _ref;

  /// Cria (id null) ou altera uma recorrente.
  Future<void> save({
    int? id,
    required String name,
    required double amount,
    required String accountId,
    required String matchText,
    String? sourceTxId,
  }) async {
    final db = _ref.read(databaseProvider);
    if (id == null) {
      await db.addRecurring(
        name: name,
        amount: amount,
        accountId: accountId,
        matchText: matchText,
        sourceTxId: sourceTxId,
      );
    } else {
      await db.updateRecurring(id, name: name, amount: amount, accountId: accountId, matchText: matchText);
    }
    _ref.invalidate(localDataProvider);
  }

  Future<void> delete(int id) async {
    await _ref.read(databaseProvider).deleteRecurring(id);
    _ref.invalidate(localDataProvider);
  }
}
