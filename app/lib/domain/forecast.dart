/// Faturas (atual e próxima) e previsão do mês: quanto sai e quanto resta do salário.
library;

import 'classify.dart';
import 'cycles.dart';
import 'dates.dart';
import 'models.dart';
import 'money.dart';
import 'recurring.dart';

/// Fração do mês que ainda falta depois de hoje (0 no último dia).
double remainingMonthFraction(String month, String today) {
  final cur = monthOf(today);
  if (month.compareTo(cur) > 0) return 1;
  if (month.compareTo(cur) < 0) return 0;
  final days = daysInMonth(month);
  return (days - int.parse(today.substring(8, 10))) / days;
}

int _byDateDesc(ClassifiedTx a, ClassifiedTx b) => b.dateIso.compareTo(a.dateIso);

/// Itens de lista (gastos e "Não contar"), mais recentes primeiro.
List<ClassifiedTx> _listItems(Iterable<ClassifiedTx> txs) => stableSorted(txs.where((t) => t.isListed), _byDateDesc);

double _ownTotal(List<ClassifiedTx> items) => round2(sumOf(items.where((t) => !t.isIgnored), (t) => t.value));
double _ignoredTotal(List<ClassifiedTx> items) => round2(sumOf(items.where((t) => t.isIgnored), (t) => t.value));

class BillView {
  const BillView({
    required this.billMonth,
    required this.closed,
    required this.closeDate,
    required this.installmentsTotal,
    required this.installmentsCount,
    required this.othersTotal,
    required this.launched,
    required this.estimate,
    required this.estimateDetail,
    required this.total,
    required this.officialTotal,
    required this.items,
    required this.itemsTotal,
    required this.itemsCount,
    required this.ignoredTotal,
    this.predicted = const [],
    this.predictedTotal = 0,
  });

  final String billMonth;

  /// Todos os cartões já fecharam esta fatura.
  final bool closed;

  /// Último fechamento entre os cartões.
  final String closeDate;
  final double installmentsTotal;
  final int installmentsCount;

  /// Compras à vista, estornos e encargos já lançados.
  final double othersTotal;
  final double launched;

  /// Compras que ainda vão entrar (só com a fatura aberta).
  final double estimate;
  final String estimateDetail;
  final double total;

  /// Soma das faturas oficiais do banco que vencem no mês (null se ainda não há).
  final double? officialTotal;

  /// Itens lançados, inclusive os "Não contar" (fora dos totais).
  final List<ClassifiedTx> items;
  final double itemsTotal;
  final int itemsCount;
  final double ignoredTotal;

  /// Recorrentes do cartão previstas nesta fatura (a real ainda não chegou).
  final List<Recurring> predicted;

  /// Soma das previstas (já incluída em [total]).
  final double predictedTotal;
}

/// A fatura (de todos os cartões) que vence em `billMonth`: parcelas, outras compras
/// já lançadas, estimativa do que ainda entra (se aberta), recorrentes previstas, total
/// oficial (se fechada) e os itens.
BillView billView(
  List<ClassifiedTx> txs,
  List<Bill> bills,
  String billMonth,
  String today, {
  bool includeCardEstimate = true,
  int avgMonths = 3,
  List<Recurring> recurrings = const [],
}) {
  final card = txs.where((t) => t.isCard && t.kind == TxKind.expense).toList();
  final cycles = cardCycles(txs, bills);
  final ids = cycles.keys.toList();
  final inBill = card.where((t) => t.billMonth == billMonth).toList();
  final inst = inBill.where((t) => t.isInstallment).toList();
  final installmentsTotal = round2(sumOf(inst, (t) => t.spend));
  final launched = round2(sumOf(inBill, (t) => t.spend));
  final closed = ids.isNotEmpty && ids.every((id) => billMonth.compareTo(cycles[id]!.openBillMonth(today)) < 0);
  final closeDates = [for (final id in ids) cycles[id]!.close(billMonth)]..sort();

  final cardRecurrings = recurrings.where((r) => r.isCard).toList();
  var est = 0.0;
  final parts = <String>[];
  if (includeCardEstimate) {
    for (final id in ids) {
      final cy = cycles[id]!;
      final open = cy.openBillMonth(today);
      if (billMonth.compareTo(open) < 0) continue;
      final frac = cy.remainingFraction(billMonth, today);
      if (frac <= 0) continue;
      final past = [for (var i = 1; i <= avgMonths; i++) monthAdd(open, -i)];
      final avg =
          sumOf(
            card.where(
              (t) =>
                  t.accountId == id &&
                  !t.isInstallment &&
                  past.contains(t.billMonth) &&
                  !matchesAnyRecurring(t, cardRecurrings),
            ),
            (t) => t.spend,
          ) /
          avgMonths;
      est += avg * frac;
      parts.add(
        'média de compras à vista das faturas ${monthLabel(past.last)}–${monthLabel(past.first)} '
        '(${brl(avg)}) × ${(frac * 100).round()}% do ciclo que falta',
      );
    }
  }
  final predicted = pendingCardRecurrings(txs, recurrings, cycles, billMonth, today);
  final predictedTotal = round2(sumOf(predicted, (r) => r.amount));
  final official = bills.where((b) => b.billMonth == billMonth).toList();
  final items = _listItems(txs.where((t) => t.isCard && t.billMonth == billMonth));
  return BillView(
    billMonth: billMonth,
    closed: closed,
    closeDate: closeDates.isEmpty ? '' : closeDates.last,
    installmentsTotal: installmentsTotal,
    installmentsCount: inst.length,
    othersTotal: round2(launched - installmentsTotal),
    launched: launched,
    estimate: round2(est),
    estimateDetail: parts.join('; '),
    total: round2(launched + est + predictedTotal),
    officialTotal: official.isEmpty ? null : round2(sumOf(official, (b) => b.totalAmount)),
    items: items,
    itemsTotal: _ownTotal(items),
    itemsCount: items.where((t) => !t.isIgnored).length,
    ignoredTotal: _ignoredTotal(items),
    predicted: predicted,
    predictedTotal: predictedTotal,
  );
}

/// A mesma fatura (`billMonth`) separada por cartão, na ordem dos ids. Cada cartão usa
/// o próprio ciclo; a soma dos totais (e dos itens) é a de [billView] com todos.
Map<String, BillView> billViewsByCard(
  List<ClassifiedTx> txs,
  List<Bill> bills,
  String billMonth,
  String today, {
  bool includeCardEstimate = true,
  int avgMonths = 3,
  List<Recurring> recurrings = const [],
}) {
  final ids = cardCycles(txs, bills).keys.toList()..sort();
  return {
    for (final id in ids)
      id: billView(
        txs.where((t) => t.accountId == id).toList(),
        bills.where((b) => b.accountId == id).toList(),
        billMonth,
        today,
        includeCardEstimate: includeCardEstimate,
        avgMonths: avgMonths,
        recurrings: recurrings.where((r) => r.accountId == id).toList(),
      ),
  };
}

class ForecastLine {
  ForecastLine({required this.label, required this.amount, required this.detail, required this.estimate});

  final String label;
  final double amount;
  String detail;
  final bool estimate;
}

class MonthForecast {
  const MonthForecast({
    required this.month,
    required this.isCurrentMonth,
    required this.salary,
    required this.lines,
    required this.total,
    required this.remaining,
    required this.installmentsTotal,
    required this.items,
    required this.itemsTotal,
    required this.itemsCount,
    required this.ignoredTotal,
    this.predicted = const [],
  });

  final String month;
  final bool isCurrentMonth;
  final double salary;
  final List<ForecastLine> lines;
  final double total;

  /// "Resta no mês": salário − total.
  final double remaining;
  final double installmentsTotal;
  final List<ClassifiedTx> items;
  final double itemsTotal;
  final int itemsCount;
  final double ignoredTotal;

  /// Recorrentes previstas no mês (cartão e conta) cuja cobrança real ainda não chegou.
  final List<Recurring> predicted;
}

String _names(List<Recurring> rs) => rs.map((r) => '${r.name} (${brl(r.amount)})').join(', ');

/// Quanto sai em `target` ('YYYY-MM', mês-calendário de pagamento): o mês atual ou um
/// mês futuro. Visão de caixa: o que sai da conta no mês.
///
/// 1. Fatura do cartão que vence no mês: parcelas e demais compras já lançadas nela.
/// 2. Se a fatura ainda não fechou: média das compras à vista das últimas faturas
///    fechadas × fração do ciclo que ainda falta (por cartão).
/// 3. Mês atual: Pix/débitos já feitos na conta.
/// 4. Estimativa do que ainda vai sair na conta: média mensal dos gastos da conta
///    nos últimos meses × fração do mês que falta.
/// 5. Recorrentes previstas (cartão e conta) cuja cobrança real ainda não chegou; as
///    transações que casam com recorrentes ficam fora das médias de 2 e 4.
///
/// `items` lista tudo o que já está lançado (1 e 3), inclusive os "Não contar".
MonthForecast forecastMonth(
  List<ClassifiedTx> txs,
  List<Bill> bills,
  String target,
  String today,
  double salary, {
  bool includeCardEstimate = true,
  bool includeBankOther = true,
  int avgMonths = 3,
  List<Recurring> recurrings = const [],
}) {
  final cur = monthOf(today);
  final lines = <ForecastLine>[];

  // 1–2. fatura do cartão que vence no mês (+ estimativa, se aberta)
  final bv = billView(
    txs,
    bills,
    target,
    today,
    includeCardEstimate: includeCardEstimate,
    avgMonths: avgMonths,
    recurrings: recurrings,
  );
  final billNote = 'fatura que vence em ${monthLabel(target)}${bv.closed ? ' (fechada)' : ''}';
  lines
    ..add(
      ForecastLine(
        label: 'Fatura do cartão — parcelas',
        amount: bv.installmentsTotal,
        detail: '${bv.installmentsCount} parcelas; $billNote',
        estimate: false,
      ),
    )
    ..add(
      ForecastLine(
        label: 'Fatura do cartão — outras compras já lançadas',
        amount: bv.othersTotal,
        detail: 'compras à vista, estornos e encargos já na $billNote',
        estimate: false,
      ),
    );
  if (bv.estimateDetail.isNotEmpty) {
    lines.add(
      ForecastLine(
        label: 'Fatura do cartão — compras que ainda vão entrar',
        amount: bv.estimate,
        detail: bv.estimateDetail,
        estimate: true,
      ),
    );
  }

  if (bv.predicted.isNotEmpty) {
    lines.add(
      ForecastLine(
        label: 'Fatura do cartão — recorrentes previstas',
        amount: bv.predictedTotal,
        detail: '${_names(bv.predicted)}; ainda não lançadas na fatura',
        estimate: true,
      ),
    );
  }

  // 3. gastos na conta já feitos no mês
  bool bankDoneInMonth(ClassifiedTx t) => !t.isCard && t.month == target && t.localDate.compareTo(today) <= 0;
  final bankDone = txs.where((t) => bankDoneInMonth(t) && t.kind == TxKind.expense).toList();
  if (target.compareTo(cur) <= 0) {
    lines.add(
      ForecastLine(
        label: 'Gastos na conta já feitos',
        amount: round2(sumOf(bankDone, (t) => t.spend)),
        detail: '${bankDone.length} Pix/débitos em ${monthLabel(target)} até hoje',
        estimate: false,
      ),
    );
  }

  // 4. estimativa do que ainda vai sair na conta
  final bankRecurrings = recurrings.where((r) => r.isBank).toList();
  if (includeBankOther) {
    final pastM = [for (var j = 1; j <= avgMonths; j++) monthAdd(cur, -j)];
    final avgBank =
        sumOf(
          txs.where(
            (t) =>
                !t.isCard &&
                t.kind == TxKind.expense &&
                pastM.contains(t.month) &&
                !matchesAnyRecurring(t, bankRecurrings),
          ),
          (t) => t.spend,
        ) /
        avgMonths;
    final fracM = remainingMonthFraction(target, today);
    if (avgBank != 0 && fracM > 0) {
      lines.add(
        ForecastLine(
          label: target == cur ? 'Gastos na conta — estimativa até o fim do mês' : 'Gastos na conta — estimativa',
          amount: round2(avgBank * fracM),
          detail:
              'média mensal de ${monthLabel(pastM.last)} a ${monthLabel(pastM.first)} (${brl(avgBank)})'
              '${fracM < 1 ? ' × ${(fracM * 100).round()}% do mês que falta' : ''}',
          estimate: true,
        ),
      );
    }
  }

  // 5. recorrentes da conta que ainda vão sair no mês
  final bankPredicted = pendingBankRecurrings(txs, recurrings, target, today);
  if (bankPredicted.isNotEmpty) {
    lines.add(
      ForecastLine(
        label: 'Conta — recorrentes previstas',
        amount: round2(sumOf(bankPredicted, (r) => r.amount)),
        detail: '${_names(bankPredicted)}; ainda não saíram em ${monthLabel(target)}',
        estimate: true,
      ),
    );
  }

  final items = stableSorted([...bv.items, ..._listItems(txs.where(bankDoneInMonth))], _byDateDesc);
  final ignoredTotal = _ignoredTotal(items);
  if (ignoredTotal != 0) {
    lines[0].detail += '; sem os itens marcados "Não contar" (${brl(ignoredTotal)})';
  }
  final total = round2(sumOf(lines, (l) => l.amount));
  return MonthForecast(
    month: target,
    isCurrentMonth: target == cur,
    salary: salary,
    lines: lines,
    total: total,
    remaining: round2(salary - total),
    installmentsTotal: bv.installmentsTotal,
    items: items,
    itemsTotal: _ownTotal(items),
    itemsCount: items.where((t) => !t.isIgnored).length,
    ignoredTotal: ignoredTotal,
    predicted: [...bv.predicted, ...bankPredicted],
  );
}
