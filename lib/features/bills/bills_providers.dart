/// Estado da aba "Faturas": a fatura atual e a próxima.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/domain.dart';
import '../transactions/ledger_providers.dart';

/// Uma fatura (atual ou próxima): o total de todos os cartões e o recorte por cartão.
class BillPeriod {
  const BillPeriod({required this.title, required this.all, required this.byCard});

  /// "Fatura atual" ou "Próxima fatura".
  final String title;
  final BillView all;
  final Map<String, BillView> byCard;
}

/// Fatura atual (vence no mês corrente) e a próxima (null: sem transações): o que já
/// foi lançado e as recorrentes cadastradas.
final billsProvider = FutureProvider<List<BillPeriod>?>((ref) async {
  final data = await ref.watch(localDataProvider.future);
  if (data.txs.isEmpty) return null;
  final today = ref.watch(todayProvider);
  final cur = monthOf(today);
  final txs = data.withProjected(today);
  return [
    for (final (title, month) in [('Fatura atual', cur), ('Próxima fatura', monthAdd(cur, 1))])
      BillPeriod(
        title: title,
        all: billView(txs, data.bills, month, today, recurrings: data.recurrings),
        byCard: billViewsByCard(txs, data.bills, month, today, recurrings: data.recurrings),
      ),
  ];
});
