/// Faturas (atual e próxima) e previsão do mês: quanto sai e quanto resta do salário.
library;

import 'classify.dart';
import 'cycles.dart';
import 'dates.dart';
import 'labels.dart';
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

double _ignoredTotal(Iterable<ClassifiedTx> items) => round2(sumOf(items.where((t) => t.isIgnored), (t) => t.value));

/// Uma lista de itens lançados (gastos e "Não contar"), mais recentes primeiro, com os
/// totais: os "Não contar" continuam na lista, mas fora de [total] e [count].
class ItemGroup {
  ItemGroup._(this.list)
    : total = round2(sumOf(list.where((t) => !t.isIgnored), (t) => t.value)),
      count = list.where((t) => !t.isIgnored).length,
      ignoredTotal = _ignoredTotal(list);

  /// Os itens de lista entre `txs`.
  factory ItemGroup.of(Iterable<ClassifiedTx> txs) =>
      ItemGroup._(stableSorted(txs.where((t) => t.isListed), _byDateDesc));

  final List<ClassifiedTx> list;
  final double total;
  final int count;
  final double ignoredTotal;
}

class BillView {
  const BillView({
    required this.billMonth,
    required this.closed,
    required this.closeDate,
    required this.installmentsTotal,
    required this.installmentsCount,
    required this.othersTotal,
    required this.launched,
    required this.total,
    required this.officialTotal,
    required this.items,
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

  /// Lançado + recorrentes previstas.
  final double total;

  /// Soma das faturas oficiais do banco que vencem no mês (null se ainda não há).
  final double? officialTotal;

  /// Itens lançados, inclusive os "Não contar" (fora dos totais).
  final ItemGroup items;

  /// Recorrentes do cartão previstas nesta fatura (a real ainda não chegou).
  final List<Recurring> predicted;

  /// Soma das previstas (já incluída em [total]).
  final double predictedTotal;
}

/// A fatura (de todos os cartões) que vence em `billMonth`: parcelas, outras compras
/// já lançadas, recorrentes previstas, total oficial (se fechada) e os itens. Sem
/// estimativa das compras à vista que ainda vão entrar (pouco confiável; saiu do produto
/// em 05/12/2026).
BillView billView(
  List<ClassifiedTx> txs,
  List<Bill> bills,
  String billMonth,
  String today, {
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

  final predicted = pendingCardRecurrings(txs, recurrings, cycles, billMonth, today);
  final predictedTotal = round2(sumOf(predicted, (r) => r.amount));
  final official = bills.where((b) => b.billMonth == billMonth).toList();
  return BillView(
    billMonth: billMonth,
    closed: closed,
    closeDate: closeDates.isEmpty ? '' : closeDates.last,
    installmentsTotal: installmentsTotal,
    installmentsCount: inst.length,
    othersTotal: round2(launched - installmentsTotal),
    launched: launched,
    total: round2(launched + predictedTotal),
    officialTotal: official.isEmpty ? null : round2(sumOf(official, (b) => b.totalAmount)),
    items: ItemGroup.of(txs.where((t) => t.isCard && t.billMonth == billMonth)),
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
        recurrings: recurrings.where((r) => r.accountId == id).toList(),
      ),
  };
}

class ForecastLine {
  const ForecastLine({required this.label, required this.amount, required this.detail, required this.estimate});

  final String label;
  final double amount;
  final String detail;
  final bool estimate;
}

class MonthForecast {
  const MonthForecast({
    required this.month,
    required this.salary,
    required this.lines,
    required this.total,
    required this.remaining,
    required this.cardItems,
    required this.bankItems,
    this.predicted = const [],
  });

  final String month;
  final double salary;
  final List<ForecastLine> lines;
  final double total;

  /// "Resta no mês": salário − total.
  final double remaining;

  /// Itens da fatura que vence no mês.
  final ItemGroup cardItems;

  /// Pix e débitos da conta já feitos no mês (até hoje).
  final ItemGroup bankItems;

  /// Recorrentes previstas no mês (cartão e conta) cuja cobrança real ainda não chegou.
  final List<Recurring> predicted;
}

String _names(List<Recurring> rs) => rs.map((r) => '${r.name} (${brl(r.amount)})').join(', ');

/// Quanto sai em `target` ('YYYY-MM', mês-calendário de pagamento): o mês atual ou um
/// mês futuro. Visão de caixa: o que sai da conta no mês.
///
/// 1. Fatura do cartão que vence no mês: parcelas e demais compras já lançadas nela.
/// 2. Mês atual: Pix/débitos já feitos na conta.
/// 3. Estimativa do que ainda vai sair na conta: média mensal dos gastos da conta
///    nos últimos meses × fração do mês que falta.
/// 4. Recorrentes previstas (cartão e conta) cuja cobrança real ainda não chegou; as
///    transações que casam com recorrentes ficam fora da média de 3.
///
/// `cardItems` e `bankItems` listam o que já está lançado (1 e 2), inclusive os "Não contar".
MonthForecast forecastMonth(
  List<ClassifiedTx> txs,
  List<Bill> bills,
  String target,
  String today,
  double salary, {
  bool includeBankOther = true,
  int avgMonths = 3,
  List<Recurring> recurrings = const [],
}) {
  final cur = monthOf(today);
  final lines = <ForecastLine>[];

  // 1. fatura do cartão que vence no mês
  final bv = billView(txs, bills, target, today, recurrings: recurrings);
  bool bankDoneInMonth(ClassifiedTx t) => !t.isCard && t.month == target && t.localDate.compareTo(today) <= 0;
  final bankItems = ItemGroup.of(txs.where(bankDoneInMonth));
  final ignoredTotal = _ignoredTotal([...bv.items.list, ...bankItems.list]);
  final billNote = 'fatura que vence em ${monthLabel(target)}${bv.closed ? ' (fechada)' : ''}';
  lines
    ..add(
      ForecastLine(
        label: 'Fatura do cartão — parcelas',
        amount: bv.installmentsTotal,
        detail:
            '${plural(bv.installmentsCount, 'parcela', 'parcelas')}; $billNote'
            '${ignoredTotal != 0 ? '; sem os itens marcados "Não contar" (${brl(ignoredTotal)})' : ''}',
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

  // 2. gastos na conta já feitos no mês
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

  // 3. estimativa do que ainda vai sair na conta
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

  // 4. recorrentes da conta que ainda vão sair no mês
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

  final total = round2(sumOf(lines, (l) => l.amount));
  return MonthForecast(
    month: target,
    salary: salary,
    lines: lines,
    total: total,
    remaining: round2(salary - total),
    cardItems: bv.items,
    bankItems: bankItems,
    predicted: [...bv.predicted, ...bankPredicted],
  );
}
