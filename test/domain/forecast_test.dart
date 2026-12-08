// Faturas e previsão do mês (dados sintéticos).
import 'package:controle_financeiro/data/pluggy_json.dart';
import 'package:controle_financeiro/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixture.dart';

Matcher approx(double v, [double tol = 0.01]) => closeTo(v, tol);

void main() {
  test('fatura sem data de fechamento ou de vencimento não derruba Faturas e Mês atual', () {
    // a mais recente (dez) vem sem fechamento: o ciclo sai das válidas (fecha dia 1)
    final noClose = normalizeBill('card', {'id': 'x', 'dueDate': '2026-12-08T00:00:00.000Z', 'totalAmount': 10});
    final noDue = normalizeBill('card', {'id': 'y', 'billClosingDate': '2027-01-01T00:00:00.000Z'});
    expect([noClose.isValid, noDue.isValid, bills.first.isValid], [false, false, true]);
    final all = [...bills, noClose, noDue];
    final txs = fixture();
    final bv = billView(txs, all, '2026-12', today);
    expect(bv.closeDate, '2026-12-01');
    expect(cycleFromBills(all).closingDay, 1);
    expect(() => forecastMonth(txs, all, '2026-11', today, 0), returnsNormally);
    expect(billCheck(txs, all).map((r) => r.billMonth), ['2026-11', '2026-10', '2026-09', '2026-08']);
    expect(mergeBills(all, [noClose]).map((b) => b.id), ['b11', 'b10', 'b9', 'b8']);
  });

  test('previsão do próximo mês', () {
    final fc = forecastMonth(fixture(), bills, '2026-12', today, 5000);
    final lines = linesOf(fc);
    expect(lines['Fatura do cartão — parcelas'], 100);
    expect(lines['Fatura do cartão — outras compras já lançadas'], 250); // 300 − 50 (estorno)
    expect(lines.containsKey('Fatura do cartão — compras que ainda vão entrar'), isFalse); // sem estimativa
    // média mensal da conta em ago–out: aluguel 1500 ×3 + padaria 90
    expect(lines['Gastos na conta — estimativa'], approx((1500 * 3 + 90) / 3));
    expect(lines.containsKey('Gastos na conta já feitos'), isFalse); // mês futuro
    expect(fc.total, approx(100 + 250 + 1530));
    expect(fc.remaining, approx(5000 - fc.total));
    expect(fc.cardItems.list.map((t) => t.id).toList()..sort(), ['d1', 'd2', 'd3']);
    expect(fc.cardItems.total, 350);
    expect(fc.bankItems.list, isEmpty);
  });

  test('mês atual: fatura que vence no mês + conta já gasta + estimativa do resto do mês', () {
    final fc = forecastMonth(fixture(), bills, '2026-11', today, 5000);
    final lines = linesOf(fc);
    expect(lines['Fatura do cartão — parcelas'], 0);
    expect(lines['Fatura do cartão — outras compras já lançadas'], 900);
    expect(lines.containsKey('Fatura do cartão — compras que ainda vão entrar'), isFalse); // já fechou
    expect(lines['Gastos na conta já feitos'], 1500); // aluguel de 05/11 (fatura paga é interna)
    expect(lines['Gastos na conta — estimativa até o fim do mês'], approx(1530 * 10 / 30));
    expect(fc.total, approx(900 + 1500 + 510));
    expect(fc.remaining, approx(5000 - 2910));
    // listas: o que já está lançado no mês, na fatura e na conta
    expect([for (final t in fc.cardItems.list) (t.id, t.value)], [('s2', 900)]);
    expect([for (final t in fc.bankItems.list) (t.id, t.value)], [('r3', 1500)]);
    expect([fc.cardItems.total, fc.cardItems.count, fc.bankItems.total, fc.bankItems.count], [900, 1, 1500, 1]);
    expect(fc.bankItems.list[0].key, 'id:r3');
  });

  test('previsão respeita as opções', () {
    final fc = forecastMonth(fixture(), bills, '2027-01', today, 5000, includeBankOther: false);
    expect(fc.lines.map((l) => l.label), [
      'Fatura do cartão — parcelas',
      'Fatura do cartão — outras compras já lançadas',
    ]);
    expect(fc.total, 100);
  });

  test('fração do mês que falta', () {
    expect(remainingMonthFraction('2026-11', today), approx(10 / 30, 1e-9));
    expect(remainingMonthFraction('2026-12', today), 1);
    expect(remainingMonthFraction('2026-10', today), 0);
    expect(remainingMonthFraction('2026-11', '2026-11-30'), 0);
  });

  test('fatura fechada aparece como fechada no detalhamento', () {
    final fc = forecastMonth(fixture(), bills, '2026-12', '2026-12-03', 0);
    expect(fc.lines[0].detail, contains('fechada'));
  });

  test('fatura por cartão: cada um com o próprio ciclo; a soma bate com o total', () {
    final txs = [
      ...fixture(),
      classifyTx(
        tx(
          'k1',
          'CREDIT',
          '2026-10-20T12:00:00Z',
          600,
          accountId: 'card2',
          paymentType: 'SINGLE',
          billMonth: '2026-11',
        ),
      ),
      classifyTx(
        tx('k2', 'CREDIT', '2026-11-18T12:00:00Z', 80, accountId: 'card2', paymentType: 'SINGLE', billMonth: '2026-12'),
      ),
    ];
    final bills2 = [
      ...bills,
      const Bill(id: 'c2', accountId: 'card2', dueDate: '2026-11-15', closingDate: '2026-11-05', totalAmount: 600),
    ];
    for (final month in ['2026-11', '2026-12', '2027-01']) {
      final all = billView(txs, bills2, month, today);
      final byCard = billViewsByCard(txs, bills2, month, today);
      expect(byCard.keys, ['card', 'card2']);
      expect(sumOf(byCard.values, (b) => b.total), approx(all.total), reason: month);
      expect(
        byCard.values.expand((b) => b.items.list).map((t) => t.id).toSet(),
        all.items.list.map((t) => t.id).toSet(),
      );
    }
    final dec = billViewsByCard(txs, bills2, '2026-12', today);
    expect(dec['card2']!.launched, 80);
    expect(dec['card2']!.items.list.single.id, 'k2');
    expect(dec['card']!.items.list.map((t) => t.id), isNot(contains('k2')));
    // fatura de nov: a do card2 tem total oficial; a do card também
    final nov = billViewsByCard(txs, bills2, '2026-11', today);
    expect([nov['card']!.officialTotal, nov['card2']!.officialTotal], [1000, 600]);
  });

  test('"Não contar" numa parcela tira a compra inteira da previsão e dos gastos, mas fica na conferência', () {
    final txs = fixture(ignoredKeys: {itemKey(rowById('d2'))});
    final t = byId(txs);
    expect(t['d2']!.kind, TxKind.ignored);
    expect(t['d2']!.spend, 0);
    expect(t['j1']!.kind, TxKind.ignored); // a outra parcela da mesma compra
    final fc = forecastMonth(txs, bills, '2026-12', today, 5000);
    expect(linesOf(fc)['Fatura do cartão — parcelas'], 0);
    expect(fc.cardItems.ignoredTotal, 100);
    final d2 = fc.cardItems.list.firstWhere((i) => i.id == 'd2'); // continua listada (para poder desmarcar)
    expect(d2.isIgnored, isTrue);
    expect(fc.cardItems.total, 250);
    expect(fc.lines[0].detail, contains('"Não contar" (R\$\u00a0100,00)'));
    expect(billView(txs, bills, '2027-01', today).installmentsTotal, 0); // vale p/ todas
    final dec = billCheck(txs, [
      ...bills,
      const Bill(id: 'b12', accountId: 'card', dueDate: '2026-12-08', closingDate: '2026-12-01', totalAmount: 350),
    ]).firstWhere((r) => r.billMonth == '2026-12');
    expect(dec.transactions, 350); // 300 + 100 − 50: a fatura oficial inclui a parcela
  });

  test('"Não contar" num Pix ou compra à vista marca só aquele item', () {
    expect(itemKey(rowById('d2')), purchaseKey(rowById('d2'))); // parcela: a compra inteira
    expect(itemKey(rowById('d1')), 'id:d1');
    final txs = fixture(ignoredKeys: {'id:r3'});
    final fc = forecastMonth(txs, bills, '2026-11', today, 0);
    expect(linesOf(fc)['Gastos na conta já feitos'], 0);
    expect(fc.bankItems.ignoredTotal, 1500);
    expect(fc.bankItems.list.firstWhere((i) => i.id == 'r3').isIgnored, isTrue);
    expect(fc.lines[0].detail, contains('"Não contar" (R\$\u00a01.500,00)'));
    expect(byId(txs)['r2']!.kind, TxKind.expense); // os outros meses do mesmo favorecido seguem contando
  });
}
