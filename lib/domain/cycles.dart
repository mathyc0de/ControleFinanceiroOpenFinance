/// Ciclo de fechamento das faturas de um cartão.
library;

import 'dart:math' as math;

import 'classify.dart';
import 'dates.dart';
import 'models.dart';

String closingDate(String month, int closingDay) => '$month-${pad2(math.min(closingDay, daysInMonth(month)))}';

class CardCycle {
  const CardCycle(this.closingDay, this.closingOffset);

  final int closingDay;

  /// Meses entre o vencimento e o fechamento (0: fecha no mês do vencimento; −1: no anterior).
  final int closingOffset;

  /// Data de fechamento da fatura que vence em `billMonth`.
  String close(String billMonth) => closingDate(monthAdd(billMonth, closingOffset), closingDay);

  /// Primeira fatura que ainda não fechou.
  String openBillMonth(String today) {
    var m = monthAdd(monthOf(today), -1);
    while (close(m).compareTo(today) <= 0) {
      m = monthAdd(m, 1);
    }
    return m;
  }

  /// Fração do ciclo da fatura `billMonth` que ainda falta depois de `today`.
  double remainingFraction(String billMonth, String today) {
    final start = close(monthAdd(billMonth, -1));
    final end = close(billMonth);
    if (today.compareTo(end) >= 0) return 0;
    final total = dayNumber(end) - dayNumber(start);
    final from = today.compareTo(start) > 0 ? today : start;
    final left = dayNumber(end) - dayNumber(from);
    return total != 0 ? (left / total).clamp(0, 1).toDouble() : 0;
  }
}

/// Ciclo a partir das faturas do cartão (só as com datas válidas).
CardCycle cycleFromBills(List<Bill> all) {
  final bills = all.where((b) => b.isValid).toList();
  if (bills.isEmpty) return const CardCycle(1, 0);
  final last = bills.reduce((a, b) => b.dueDate.compareTo(a.dueDate) > 0 ? b : a);
  final close = last.closingDate;
  final due = last.dueDate;
  final offset =
      (int.parse(close.substring(0, 4)) - int.parse(due.substring(0, 4))) * 12 +
      (int.parse(close.substring(5, 7)) - int.parse(due.substring(5, 7)));
  return CardCycle(int.parse(close.substring(8, 10)), offset);
}

/// Ciclo de cada cartão (com transações ou faturas): { accountId: ciclo }.
Map<String, CardCycle> cardCycles(List<ClassifiedTx> txs, List<Bill> bills) {
  final ids = <String>{
    for (final t in txs)
      if (t.isCard) t.accountId,
    for (final b in bills) b.accountId,
  };
  return {for (final id in ids) id: cycleFromBills(bills.where((b) => b.accountId == id).toList())};
}
