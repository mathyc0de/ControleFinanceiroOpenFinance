// Métricas do Resumo e conferência das faturas (dados sintéticos).
import 'package:controle_financeiro/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixture.dart';

void main() {
  test('"Não contar" sai do Resumo', () {
    final txs = fixture(ignoredKeys: {'id:r3'});
    final cats = {for (final r in byCategory(txs, '2026-11', today)) r.category: r};
    expect(cats['Transferências']!.current, 0); // só o de outubro (mês anterior) segue contando
    expect(cats['Transferências']!.previous, 1500);
    expect(monthlySeries(txs, today, months: 1).single.spent, 0 + 300 - 50);
    expect(topCounterparties(txs, '2026-11', today).map((r) => r.counterparty), isNot(contains('Imobiliaria')));
  });

  test('métricas', () {
    final txs = fixture();
    final cats = {for (final r in byCategory(txs, '2026-11', today)) r.category: r};
    expect(cats['Transferências']!.current, 1500);
    expect(cats.containsKey('Eletrônicos'), isFalse); // parcela futura não conta como gasto ainda
    final series = {for (final r in monthlySeries(txs, today, months: 4)) r.month: r};
    expect(series['2026-10']!.spent, 900 + 1500 + 90);
    expect(series['2026-10']!.income, 5000);
    expect(topCounterparties(txs, '2026-10', today).first.counterparty, 'Imobiliaria');
    expect(availableMonths(txs, today).first, '2026-11');
  });

  test('conferência das faturas', () {
    final chk = {for (final r in billCheck(fixture(), bills)) r.billMonth: r};
    expect(chk['2026-09']!.transactions, 900);
    expect(chk['2026-09']!.difference, 100);
    expect(chk['2026-09']!.matches, isFalse);
    BillCheckRow row(double difference) =>
        BillCheckRow(billMonth: '2026-12', accountId: 'card', total: 0, transactions: 0, difference: difference);
    expect([row(0).matches, row(0.01).matches, row(-0.01).matches, row(0.02).matches], [true, true, true, false]);
  });

  test('resumo do mês: o escolhido ou o mais recente, com KPIs e listas', () {
    final ledger = Ledger(txs: fixture(), bills: bills, accounts: const {});
    final v = summaryOf(ledger, null, today)!;
    expect(v.month, '2026-11');
    expect(v.months.first, '2026-11');
    expect(v.spent, sumOf(v.categories, (r) => r.current));
    expect(summaryOf(ledger, '2026-10', today)!.month, '2026-10');
    expect(summaryOf(ledger, '2026-10', today)!.income, 5000);
    expect(summaryOf(ledger, '1999-01', today)!.month, '2026-11'); // mês sem dados: o mais recente
    expect(summaryOf(Ledger(txs: const [], bills: bills, accounts: const {}), null, today), isNull);
  });
}
