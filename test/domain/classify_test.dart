// Classificação das transações e chaves do "Não contar" (dados sintéticos).
import 'package:controle_financeiro/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixture.dart';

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

  test('"Não contar" só vale para gastos (entrada e interna não mudam)', () {
    final txs = fixture(ignoredKeys: {'id:i0', 'id:f0'});
    expect(byId(txs)['i0']!.kind, TxKind.income);
    expect(byId(txs)['f0']!.kind, TxKind.internal);
  });
}
