// Ciclo de fechamento das faturas do cartão (dados sintéticos).
import 'package:controle_financeiro/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixture.dart';

void main() {
  test('ciclo do cartão', () {
    final cy = cycleFromBills(bills);
    expect([cy.closingDay, cy.closingOffset], [1, 0]);
    expect(cy.openBillMonth(today), '2026-12');
    expect(cy.openBillMonth('2026-12-01'), '2027-01'); // fecha no próprio dia 1
  });

  test('dia de fechamento: mês curto e fechamento adiado não mudam o ciclo', () {
    Bill b(String due, String close) => Bill(id: due, accountId: 'c', dueDate: due, closingDate: close);
    // fecha dia 30; fevereiro fechou dia 28 (limitado pelo mês)
    final short = cycleFromBills([b('2027-02-07', '2027-01-30'), b('2027-03-07', '2027-02-28')]);
    expect([short.closingDay, short.closingOffset], [30, -1]);
    expect(short.close('2027-04'), '2027-03-30');
    expect(short.openBillMonth('2027-03-29'), '2027-04'); // abril ainda aberta em 29/03
    // fecha dia 5; a última foi adiada para o dia 7 (feriado)
    final holiday = cycleFromBills([
      b('2026-09-12', '2026-09-05'),
      b('2026-10-12', '2026-10-05'),
      b('2026-11-12', '2026-11-05'),
      b('2026-12-12', '2026-12-07'),
    ]);
    expect([holiday.closingDay, holiday.closingOffset], [5, 0]);
    // fechamento do fim do mês adiado para o dia 1º do mês seguinte: a distância também é a mais frequente
    final nextMonth = cycleFromBills([
      b('2026-10-07', '2026-09-30'),
      b('2026-11-07', '2026-10-30'),
      b('2026-12-07', '2026-12-01'),
    ]);
    expect([nextMonth.closingDay, nextMonth.closingOffset], [30, -1]);
    // o cartão mudou de dia: no empate vale a mais recente
    final changed = cycleFromBills([b('2026-11-12', '2026-11-05'), b('2026-12-20', '2026-12-13')]);
    expect(changed.closingDay, 13);
    // só fevereiro: vale o dia que veio
    expect(cycleFromBills([b('2027-03-07', '2027-02-28')]).closingDay, 28);
  });

  test('ciclo com fechamento no mês anterior ao vencimento', () {
    final cy = cycleFromBills([const Bill(id: 'x', accountId: 'c', dueDate: '2026-11-05', closingDate: '2026-10-27')]);
    expect([cy.closingDay, cy.closingOffset], [27, -1]);
    expect(cy.close('2026-12'), '2026-11-27');
    expect(cy.openBillMonth('2026-11-20'), '2026-12');
    expect(cy.openBillMonth('2026-11-28'), '2027-01');
  });
}
