/// Métricas do Resumo e conferência das faturas.
library;

import 'classify.dart';
import 'dates.dart';
import 'ledger.dart';
import 'models.dart';
import 'money.dart';

/// Gastos efetivos (data da compra/parcela <= hoje), sem internas nem "Não contar".
List<ClassifiedTx> spentUntil(List<ClassifiedTx> txs, String today) =>
    txs.where((t) => t.kind == TxKind.expense && t.localDate.compareTo(today) <= 0).toList();

class CategoryRow {
  const CategoryRow({required this.category, required this.current, required this.previous, required this.change});

  /// Nome em português.
  final String category;
  final double current;
  final double previous;
  final double change;
}

List<CategoryRow> byCategory(List<ClassifiedTx> txs, String month, String today) {
  final prevMonth = monthAdd(month, -1);
  final cur = <String, double>{};
  final prev = <String, double>{};
  for (final t in spentUntil(txs, today)) {
    if (t.month == month) {
      cur[t.categoryPt] = (cur[t.categoryPt] ?? 0) + t.spend;
    } else if (t.month == prevMonth) {
      prev[t.categoryPt] = (prev[t.categoryPt] ?? 0) + t.spend;
    }
  }
  final cats = <String>{...cur.keys, ...prev.keys};
  final rows = [
    for (final c in cats)
      CategoryRow(
        category: c,
        current: round2(cur[c] ?? 0),
        previous: round2(prev[c] ?? 0),
        change: round2((cur[c] ?? 0) - (prev[c] ?? 0)),
      ),
  ].where((r) => r.current.abs() > 0.005 || r.previous.abs() > 0.005);
  return stableSorted(rows, (a, b) => b.current.compareTo(a.current));
}

class CounterpartyRow {
  const CounterpartyRow({required this.counterparty, required this.total, required this.count});

  final String counterparty;
  final double total;
  final int count;
}

List<CounterpartyRow> topCounterparties(List<ClassifiedTx> txs, String month, String today, {int n = 10}) {
  final totals = <String, double>{};
  final counts = <String, int>{};
  for (final t in spentUntil(txs, today)) {
    if (t.month != month || t.spend <= 0) continue;
    totals[t.counterparty] = (totals[t.counterparty] ?? 0) + t.spend;
    counts[t.counterparty] = (counts[t.counterparty] ?? 0) + 1;
  }
  final rows = [
    for (final k in totals.keys) CounterpartyRow(counterparty: k, total: round2(totals[k]!), count: counts[k]!),
  ];
  return stableSorted(rows, (a, b) => b.total.compareTo(a.total)).take(n).toList();
}

class MonthPoint {
  const MonthPoint({required this.month, required this.spent, required this.income});

  final String month;
  final double spent;
  final double income;
}

List<MonthPoint> monthlySeries(List<ClassifiedTx> txs, String today, {int months = 12}) {
  final cur = monthOf(today);
  final keep = [for (var i = months - 1; i >= 0; i--) monthAdd(cur, -i)];
  final spent = <String, double>{};
  final income = <String, double>{};
  for (final t in spentUntil(txs, today)) {
    spent[t.month] = (spent[t.month] ?? 0) + t.spend;
  }
  for (final t in txs) {
    if (t.kind == TxKind.income) income[t.month] = (income[t.month] ?? 0) + t.amount;
  }
  return [for (final m in keep) MonthPoint(month: m, spent: round2(spent[m] ?? 0), income: round2(income[m] ?? 0))];
}

/// Meses com alguma transação (mais recente primeiro), até hoje.
List<String> availableMonths(List<ClassifiedTx> txs, String today) {
  final seen = <String>{
    for (final t in txs)
      if (t.localDate.compareTo(today) <= 0) t.month,
  };
  return seen.toList()..sort((a, b) => b.compareTo(a));
}

class BillCheckRow {
  const BillCheckRow({
    required this.billMonth,
    required this.accountId,
    required this.total,
    required this.transactions,
    required this.difference,
  });

  final String billMonth;
  final String accountId;

  /// Total oficial da fatura.
  final double total;

  /// Soma das transações atribuídas à fatura.
  final double transactions;
  final double difference;

  /// Até 1 centavo de diferença (com folga para o arredondamento) confere.
  bool get matches => difference.abs() <= 0.015;
}

/// Soma das transações por fatura × total oficial. Usa o valor bruto: os itens
/// "Não contar" também estão na fatura oficial.
List<BillCheckRow> billCheck(List<ClassifiedTx> txs, List<Bill> bills) {
  final sums = <String, double>{};
  for (final t in txs) {
    if (t.isCard && t.kind != TxKind.internal && t.billMonth.isNotEmpty) {
      final k = '${t.accountId}|${t.billMonth}';
      sums[k] = (sums[k] ?? 0) + t.amount;
    }
  }
  final rows = [
    for (final b in bills)
      if (b.isValid)
        () {
          final s = round2(sums['${b.accountId}|${b.billMonth}'] ?? 0);
          return BillCheckRow(
            billMonth: b.billMonth,
            accountId: b.accountId,
            total: round2(b.totalAmount),
            transactions: s,
            difference: round2(b.totalAmount - s),
          );
        }(),
  ];
  return stableSorted(rows, (a, b) => b.billMonth.compareTo(a.billMonth));
}

/// Tudo o que a aba Resumo mostra para um mês.
class SummaryView {
  const SummaryView({
    required this.month,
    required this.months,
    required this.categories,
    required this.spent,
    required this.previous,
    required this.income,
    required this.top,
    required this.series,
    required this.checks,
  });

  final String month;

  /// Meses disponíveis no seletor, do mais recente para o mais antigo.
  final List<String> months;
  final List<CategoryRow> categories;

  /// Gasto no mês e no mês anterior (soma das categorias) e entradas no mês.
  final double spent;
  final double previous;
  final double income;
  final List<CounterpartyRow> top;
  final List<MonthPoint> series;
  final List<BillCheckRow> checks;
}

/// Monta o Resumo de `month` (null: o mês mais recente com transações; sem nenhum
/// mês até hoje, null).
SummaryView? summaryOf(Ledger data, String? month, String today) {
  final months = availableMonths(data.txs, today);
  if (months.isEmpty) return null;
  final m = month != null && months.contains(month) ? month : months.first;
  final cats = byCategory(data.txs, m, today);
  return SummaryView(
    month: m,
    months: months,
    categories: cats,
    spent: round2(sumOf(cats, (r) => r.current)),
    previous: round2(sumOf(cats, (r) => r.previous)),
    income: round2(sumOf(data.txs.where((t) => t.kind == TxKind.income && t.month == m), (t) => t.amount)),
    top: topCounterparties(data.txs, m, today),
    series: monthlySeries(data.txs, today),
    checks: billCheck(data.txs, data.bills),
  );
}
