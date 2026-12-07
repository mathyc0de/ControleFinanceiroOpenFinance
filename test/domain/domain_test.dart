// Regras de domínio com casos sintéticos (nenhum dado real).
import 'package:controle_financeiro/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixture.dart';

Matcher approx(double v, [double tol = 0.01]) => closeTo(v, tol);

void main() {
  test('classifica sinais e movimentações internas', () {
    final t = byId(fixture());
    expect(t['d1']!.spend, 300);
    expect(t['d1']!.kind, TxKind.expense);
    expect(t['d3']!.spend, -50); // estorno reduz o gasto
    expect(t['d4']!.kind, TxKind.internal);
    expect(t['d4']!.spend, 0);
    expect(t['f0']!.kind, TxKind.internal); // pagamento de fatura na conta
    expect(t['p1']!.kind, TxKind.internal); // pix para si mesmo
    expect(t['r0']!.spend, 1500);
    expect(t['r0']!.kind, TxKind.expense);
    expect(t['i0']!.kind, TxKind.income);
    expect(t['d1']!.categoryPt, 'Supermercado');
  });

  test('pagamento da fatura no cartão com categoria errada não vira estorno', () {
    ClassifiedTx card(double amount, String desc) => classifyTx(
      tx('x', 'CREDIT', '2026-11-09T12:00:00Z', amount, desc: desc, category: 'Shopping', billMonth: '2026-12'),
    );
    for (final desc in ['PAGAMENTO ON LINE', 'pagamento on line', 'Pagamento recebido']) {
      expect(card(-300, desc).kind, TxKind.internal, reason: desc);
      expect(card(-300, desc).spend, 0);
    }
    expect(card(-80, 'Loja Exemplo').spend, -80); // estorno de verdade continua
    expect(card(120, 'Pagamento Loja').kind, TxKind.expense); // compra, não crédito
    // na conta corrente, "Pagamento de boleto" continua sendo gasto
    final boleto = classifyTx(
      tx('b', 'BANK', '2026-11-09T12:00:00Z', -90, desc: 'Pagamento de boleto', category: 'Services'),
    );
    expect(boleto.kind, TxKind.expense);
    // a fatura: só a compra conta
    final txs = [card(500, 'Loja Parcelada'), card(-300, 'PAGAMENTO ON LINE')];
    expect(billView(txs, const [], '2026-12', '2026-12-05').launched, 500);
  });

  test('mês local usa o fuso de Brasília', () {
    final t = classifyTx(tx('x', 'BANK', '2026-12-01T02:00:00Z', -10));
    expect(t.month, '2026-11'); // 23h do dia 30/11 em Brasília
    expect(todayLocal(DateTime.parse('2026-12-01T02:00:00Z')), '2026-11-30');
    // data sem fuso vale UTC, como no JavaScript
    expect(localDateOf('2026-11-01'), '2026-10-31');
  });

  test('ciclo do cartão', () {
    final cy = cycleFromBills(bills);
    expect([cy.closingDay, cy.closingOffset], [1, 0]);
    expect(cy.openBillMonth(today), '2026-12');
    expect(cy.openBillMonth('2026-12-01'), '2027-01'); // fecha no próprio dia 1
  });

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

  test('chave da compra parcelada agrupa as parcelas', () {
    final d2 = rowById('d2');
    final j1 = rowById('j1');
    expect(purchaseKey(d2), isNotEmpty);
    expect(purchaseKey(d2), purchaseKey(j1)); // 2/10 e 3/10 da mesma compra
    expect(purchaseKey(rowById('d1')), ''); // compra à vista não tem chave
    final other = tx(
      'd2',
      'CREDIT',
      d2.dateIso,
      100,
      desc: 'TV 2/10',
      paymentType: 'INSTALLMENT',
      total: 12,
      pd: d2.purchaseDate,
    );
    expect(purchaseKey(other), isNot(purchaseKey(d2)));
    // a data da compra não entra na chave (há banco que a muda entre as parcelas)
    expect(purchaseKey(j1.copyWith(purchaseDate: '2026-11-13T20:00:00Z')), purchaseKey(d2));
    expect(purchaseKey(d2.copyWith(purchaseDate: '')), purchaseKey(j1.copyWith(purchaseDate: '')));
    // centavos diferentes na 1ª parcela não separam a compra na hora de casar a marcação
    final cents = d2.copyWith(amount: 100.07);
    expect(classifyTx(cents, ignoredKeys: {itemKey(d2)}).isIgnored, isTrue);
    expect(classifyTx(d2, ignoredKeys: {itemKey(cents)}).isIgnored, isTrue);
    expect(baseDescription('Loja X 12/12'), 'Loja X');
  });

  test('"Não contar" numa parcela vale para a compra inteira mesmo se o banco muda a data da compra', () {
    final p2 = rowById('d2'); // 2/10, compra em 13/10
    final p3 = rowById('j1').copyWith(purchaseDate: '2026-11-13T00:00:00Z'); // 3/10, o banco mudou a data
    final cs = classifyAll([p2, p3], ignoredKeys: {itemKey(p2)});
    expect(cs.map((c) => c.isIgnored), [true, true]);
    final projected = projectedInstallments(cs, bills, today);
    expect(projected, isNotEmpty);
    expect(projected.every((t) => t.isIgnored), isTrue); // inclusive as previstas
  });

  test('"Não contar": compras diferentes na mesma loja e no mesmo dia não se misturam', () {
    Tx p(String id, int n, String bill, double amount) => tx(
      id,
      'CREDIT',
      '2026-11-10T12:00:00Z',
      amount,
      desc: 'Loja $n/3',
      paymentType: 'INSTALLMENT',
      billMonth: bill,
      inst: n,
      total: 3,
      pd: '2026-11-10T12:00:00Z',
    );
    final a = p('a', 1, '2026-12', 100);
    final b = p('b', 1, '2026-12', 40);
    expect(itemKey(a), isNot(itemKey(b)));
    expect(classifyAll([a, b], ignoredKeys: {itemKey(a)}).map((c) => c.isIgnored), [true, false]);
    // a mesma compra com centavos de arredondamento diferentes (33,50 e 33,49) é uma só
    final c1 = p('c1', 1, '2026-12', 33.50).copyWith(purchaseDate: '');
    final c2 = p('c2', 2, '2027-01', 33.49).copyWith(purchaseDate: '');
    expect(classifyAll([c1, c2], ignoredKeys: {itemKey(c1)}).map((c) => c.isIgnored), [true, true]);
    expect(classifyAll([c1, c2], ignoredKeys: {itemKey(c2)}).map((c) => c.isIgnored), [true, true]);
    // 1ª parcela com juros (101,50; as outras 100): ainda a mesma compra
    final j1 = p('j1', 1, '2026-12', 101.50);
    final j2 = p('j2', 2, '2027-01', 100);
    expect(classifyAll([j1, j2], ignoredKeys: {itemKey(j1)}).map((c) => c.isIgnored), [true, true]);
  });

  test('marcações que valem para um item (para desmarcar a compra inteira)', () {
    final d2 = rowById('d2');
    final j1 = rowById('j1').copyWith(amount: 99.99);
    final marks = IgnoredMarks({itemKey(d2), 'id:d1', 'outra'});
    expect(marks.of(j1), [itemKey(d2)]);
    expect(marks.of(rowById('d1')), ['id:d1']);
    expect(marks.of(rowById('r0')), isEmpty);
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
    expect(fc.lines[0].detail, contains('"Não contar" (R\$ 100,00)'));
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
    expect(fc.lines[0].detail, contains('"Não contar" (R\$ 1.500,00)'));
    expect(byId(txs)['r2']!.kind, TxKind.expense); // os outros meses do mesmo favorecido seguem contando
  });

  test('"Não contar" sai do Resumo', () {
    final txs = fixture(ignoredKeys: {'id:r3'});
    final cats = {for (final r in byCategory(txs, '2026-11', today)) r.category: r};
    expect(cats['Transferências']!.current, 0); // só o de outubro (mês anterior) segue contando
    expect(cats['Transferências']!.previous, 1500);
    expect(monthlySeries(txs, today, months: 1).single.spent, 0 + 300 - 50);
    expect(topCounterparties(txs, '2026-11', today).map((r) => r.counterparty), isNot(contains('Imobiliaria')));
  });

  test('"Não contar" só vale para gastos (entrada e interna não mudam)', () {
    final txs = fixture(ignoredKeys: {'id:i0', 'id:f0'});
    expect(byId(txs)['i0']!.kind, TxKind.income);
    expect(byId(txs)['f0']!.kind, TxKind.internal);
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

  test('normaliza transação da Pluggy e o favorecido', () {
    final raw = <String, Object?>{
      'id': 't',
      'date': '2026-11-10T12:00:00.000Z',
      'description': 'Transferência enviada pelo Pix|FULANO DE TAL',
      'amount': -10,
      'status': 'POSTED',
      'category': 'Transfers',
      'merchant': null,
      'creditCardMetadata': null,
    };
    final r = normalizePluggyTx(raw, const Account(id: 'acc', type: 'BANK'));
    expect(r.counterparty, 'FULANO DE TAL');
    expect(r.billMonth, '');
    expect(r.amount, -10);
    final card = normalizePluggyTx({
      ...raw,
      'description': 'Academia Exemplo 2/12',
      'merchant': {'name': 'Academia Exemplo LTDA'},
      'creditCardMetadata': {
        'paymentType': 'INSTALLMENT',
        'billForecastDate': '2027-01',
        'installmentNumber': 2,
        'totalInstallments': 12,
        'purchaseDate': '2026-10-13T20:12:20.001Z',
      },
    }, const Account(id: 'c', type: 'CREDIT'));
    expect(card.purchaseDate, '2026-10-13T20:12:20.001Z');
    expect(card.counterparty, 'Academia Exemplo LTDA');
    expect([card.billMonth, card.installmentNumber, card.totalInstallments], ['2027-01', 2, 12]);
    expect(card.accountType, 'CREDIT');
  });

  test('compra em moeda estrangeira usa o valor na moeda da conta', () {
    final raw = <String, Object?>{
      'id': 'fx',
      'date': '2026-11-08T12:00:00.000Z',
      'description': 'Assinatura Exemplo',
      'amount': 20,
      'currencyCode': 'USD',
      'amountInAccountCurrency': 110.5,
      'status': 'POSTED',
      'category': 'Services',
      'creditCardMetadata': {'paymentType': 'CASH', 'billForecastDate': '2026-12'},
    };
    const c = Account(id: 'c', type: 'CREDIT');
    expect(normalizePluggyTx(raw, c).amount, 110.5);
    // sem conversão (compra em reais): continua usando amount
    final brlTx = {...raw, 'currencyCode': 'BRL', 'amount': 42, 'amountInAccountCurrency': null};
    expect(normalizePluggyTx(brlTx, c).amount, 42);
    expect(normalizePluggyTx({...brlTx}..remove('amountInAccountCurrency'), c).amount, 42);
  });

  test('normaliza conta, fatura e item', () {
    final a = normalizeAccount('item', {
      'id': 'a',
      'name': 'Cartão Exemplo',
      'type': 'CREDIT',
      'balance': 12.5,
      'creditData': {'creditLimit': 1000, 'availableCreditLimit': 987.5},
    });
    expect([a.itemId, a.type, a.balance, a.creditLimit, a.availableCredit], ['item', 'CREDIT', 12.5, 1000, 987.5]);
    final b = normalizeBill('a', {
      'id': 'b',
      'dueDate': '2026-12-08T00:00:00.000Z',
      'billClosingDate': '2026-12-01T00:00:00.000Z',
      'totalAmount': 350,
    });
    expect([b.dueDate, b.closingDate, b.billMonth, b.totalAmount], ['2026-12-08', '2026-12-01', '2026-12', 350]);
    final i = normalizeItem({
      'id': 'x',
      'status': 'LOGIN_ERROR',
      'error': {'code': 'E', 'message': 'Consentimento revogado'},
      'connector': {'name': 'MeuPluggy'},
    });
    expect(
      [i.status, i.errorMessage, i.errorCode, i.connectorName],
      ['LOGIN_ERROR', 'Consentimento revogado', 'E', 'MeuPluggy'],
    );
  });

  test('avisos de item: status, consentimento, sem contas e dados parados', () {
    final now = DateTime.parse('2026-11-20T15:00:00Z');
    const ok = PluggyItem(
      status: 'UPDATED',
      executionStatus: 'SUCCESS',
      lastUpdatedAt: '2026-11-20T10:00:00Z',
      consentExpiresAt: '2027-11-20T00:00:00Z',
    );
    expect(itemWarnings(ok, 2, now), isEmpty);
    expect(
      itemWarnings(ok.copyWith(status: 'OUTDATED', executionStatus: 'ERROR'), 2, now).first,
      contains('falhou (ERROR)'),
    );
    expect(
      itemWarnings(ok.copyWith(status: 'LOGIN_ERROR', errorMessage: 'Consentimento revogado'), 2, now).first,
      contains('LOGIN_ERROR (Consentimento revogado)'),
    );
    expect(
      itemWarnings(ok.copyWith(consentExpiresAt: '2026-11-01T00:00:00Z'), 2, now).first,
      contains('consentimento venceu em 2026-11-01'),
    );
    expect(itemWarnings(ok, 0, now).first, contains('nenhuma conta'));
    expect(
      itemWarnings(ok.copyWith(lastUpdatedAt: '2026-11-10T00:00:00Z'), 2, now).first,
      contains('desde 2026-11-10'),
    );
    expect(itemWarnings(ok.copyWith(status: 'UPDATING'), 2, now), isEmpty); // atualizando agora: não é erro
  });

  test('cartão com limite usado e nenhuma transação vira aviso', () {
    expect(
      accountWarnings(const Account(type: 'CREDIT', balance: 300), 0).first,
      contains('não enviou nenhuma compra'),
    );
    expect(accountWarnings(const Account(type: 'CREDIT', balance: 300), 5), isEmpty);
    expect(accountWarnings(const Account(type: 'CREDIT', balance: 0), 0), isEmpty);
    expect(accountWarnings(const Account(type: 'BANK', balance: 300), 0), isEmpty);
  });

  test('nome do banco para avisos', () {
    const id = '12345678-aaaa-bbbb-cccc-dddddddddddd';
    const meu = PluggyItem(connectorName: 'MeuPluggy');
    expect(bankLabel(id, meu, [const Account(name: 'Banco Exemplo S.A. - IP')]), 'Banco Exemplo S.A.');
    expect(
      bankLabel(id, null, [
        const Account(type: 'CREDIT', name: 'Platinum'),
        const Account(type: 'BANK', name: 'Banco Z - IP'),
      ]),
      'Banco Z',
    );
    expect(bankLabel(id, meu, []), 'Banco 12345678…');
    expect(bankLabel(id, const PluggyItem(connectorName: 'Banco Y'), []), 'Banco Y');
  });

  test('rótulo da conta: tipo e nome curto', () {
    expect(shortName('Banco Exemplo S.A. - IP'), 'Banco Exemplo S.A.');
    expect(accountLabel('BANK', 'Banco Exemplo - IP'), 'Conta · Banco Exemplo');
    expect(accountLabel('CREDIT', 'Cartão Exemplo Gold Internacional Plus'), 'Cartão · Cartão Exemplo Gold Int…');
    expect(accountLabel('CREDIT', ''), 'Cartão');
  });

  test('dia de um instante ISO', () {
    expect(isoDay('2026-12-04T10:00:00.000Z'), '2026-12-04');
    expect(isoDay('2026-12'), '2026-12');
    expect(isoDay(''), '');
  });

  test('mescla atualiza, mantém o histórico e remove pendentes que sumiram', () {
    Tx r(String id, String acc, String status, String date, double amount) =>
        Tx(id: id, accountId: acc, accountType: 'BANK', status: status, dateIso: date, amount: amount);
    final existing = [
      r('a', 'x', 'POSTED', '2026-11-01', 1),
      r('old', 'x', 'POSTED', '2025-01-01', 2),
      r('gone', 'x', 'PENDING', '2026-12-01', 3),
      r('other', 'y', 'PENDING', '2026-12-02', 4),
    ];
    final merged = mergeTransactions(existing, [r('a', 'x', 'POSTED', '2026-11-01', 9)], {'x'});
    expect(merged.map((t) => t.id), ['other', 'a', 'old']);
    expect(merged.firstWhere((t) => t.id == 'a').amount, 9);
  });

  test('mescla: id repetido no que veio fica uma vez só, com a última ocorrência', () {
    Tx r(String id, double amount) =>
        Tx(id: id, accountId: 'x', accountType: 'BANK', dateIso: '2026-11-01', amount: amount);
    final merged = mergeTransactions([r('a', 1)], [r('a', 2), r('b', 5), r('a', 3)], {'x'});
    expect([for (final t in merged) '${t.id}:${t.amount}'], ['a:3.0', 'b:5.0']);
  });

  test('mescla faturas por id', () {
    const b1 = Bill(id: '1', accountId: 'c', dueDate: '2026-10-08', closingDate: '2026-10-01', totalAmount: 1);
    const b2 = Bill(id: '2', accountId: 'c', dueDate: '2026-11-08', closingDate: '2026-11-01', totalAmount: 2);
    const b1b = Bill(id: '1', accountId: 'c', dueDate: '2026-10-08', closingDate: '2026-10-01', totalAmount: 5);
    final m = mergeBills([b1, b2], [b1b]);
    expect(m.map((b) => [b.id, b.totalAmount]), [
      ['2', 2],
      ['1', 5],
    ]);
  });

  test('utilitários', () {
    expect(brl(1234.5), r'R$ 1.234,50');
    expect(brl(-0.5), r'-R$ 0,50');
    expect(brl(1234567), r'R$ 1.234.567,00');
    expect(parseBrl('5000'), 5000);
    expect(parseBrl('5.000'), 5000);
    expect(parseBrl('1.234.567'), 1234567);
    expect(parseBrl('5.000,50'), 5000.5);
    expect(parseBrl('5000,5'), 5000.5);
    expect(parseBrl('5000.50'), 5000.5);
    expect(parseBrl(r'R$ 5.000,00'), 5000);
    expect(parseBrl('1.5'), 1.5);
    for (final bad in ['', 'abc', '-10', '5,000,00', '5.00.0']) {
      expect(parseBrl(bad), isNull, reason: bad);
    }
    expect(round2(1.005), 1.01);
    expect(round2(-1.005), -1.01);
    expect(monthAdd('2026-12', 1), '2027-01');
    expect(monthAdd('2026-01', -1), '2025-12');
    expect(monthAdd('2026-01', -13), '2024-12');
    expect(monthLabel('2026-12'), 'dez/2026');
    final ids = parseItemIds('aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee, abc\naaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee');
    expect(ids, ['aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee', 'abc']);
    expect(invalidItemIds(ids), ['abc']);
    expect(categoryPt(''), 'Sem categoria');
    expect(categoryPt('Algo novo'), 'Algo novo');
  });
}
