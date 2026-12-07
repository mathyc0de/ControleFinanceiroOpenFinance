/// Ciclo de fechamento das faturas de um cartão.
library;

import 'dart:math' as math;

import 'classify.dart';
import 'dates.dart';
import 'models.dart';
import 'money.dart';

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

/// Quantas faturas recentes decidem o ciclo do cartão.
const int cycleBillsWindow = 4;

int _monthsBetween(String from, String to) =>
    (int.parse(to.substring(0, 4)) - int.parse(from.substring(0, 4))) * 12 +
    (int.parse(to.substring(5, 7)) - int.parse(from.substring(5, 7)));

/// Fechamento limitado pelo tamanho do mês (ex.: 28/02 de um cartão que fecha dia 30):
/// não diz qual é o dia de fechamento de verdade.
bool _cappedClose(String close) {
  final last = daysInMonth(monthOf(close));
  return last < 31 && int.parse(close.substring(8, 10)) == last;
}

/// O valor mais frequente; no empate, o que aparece primeiro (a fatura mais recente).
int _mode(List<int> xs) {
  final counts = <int, int>{};
  for (final x in xs) {
    counts[x] = (counts[x] ?? 0) + 1;
  }
  var best = xs.first;
  for (final x in xs) {
    if (counts[x]! > counts[best]!) best = x;
  }
  return best;
}

/// Ciclo a partir das faturas do cartão (só as com datas válidas).
///
/// Não confia só na última fatura: o banco às vezes adia o fechamento (feriado) e, num
/// mês curto, o fechamento fica limitado ao último dia (fecha dia 30 → 28/02). Por isso,
/// entre as `cycleBillsWindow` faturas mais recentes:
/// - a distância em meses entre fechamento e vencimento é a mais frequente;
/// - o dia de fechamento é o mais frequente, sem contar os fechamentos limitados pelo
///   tamanho do mês (se todos forem, vale o maior deles).
/// No empate vale a fatura mais recente (o cartão pode ter mudado de dia). O dia
/// escolhido é limitado ao último dia de cada mês ao calcular as datas (`closingDate`).
CardCycle cycleFromBills(List<Bill> all) {
  final recent = stableSorted(
    all.where((b) => b.isValid),
    (a, b) => b.dueDate.compareTo(a.dueDate),
  ).take(cycleBillsWindow).toList();
  if (recent.isEmpty) return const CardCycle(1, 0);
  int offsetOf(Bill b) => _monthsBetween(b.dueDate, b.closingDate);
  int dayOf(Bill b) => int.parse(b.closingDate.substring(8, 10));
  final offset = _mode([for (final b in recent) offsetOf(b)]);
  final same = [
    for (final b in recent)
      if (offsetOf(b) == offset) b,
  ];
  final days = [
    for (final b in same)
      if (!_cappedClose(b.closingDate)) dayOf(b),
  ];
  final day = days.isEmpty ? same.map(dayOf).reduce(math.max) : _mode(days);
  return CardCycle(day, offset);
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
