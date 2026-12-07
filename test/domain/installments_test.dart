// Parcelas previstas (dados sintéticos). O cartão da fixture fecha dia 1 e vence dia 8;
// em 20/11 a fatura de nov já fechou e a de dez está aberta.
import 'package:controle_financeiro/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixture.dart';

ClassifiedTx parcel(
  String id,
  int n,
  int total,
  String bill, {
  double amount = 100,
  String desc = 'Loja Parcelada',
  String pd = '2026-11-10T12:00:00Z',
  Set<String> ignored = const {},
}) => classifyTx(
  tx(
    id,
    'CREDIT',
    '${monthAdd(bill, -1)}-10T12:00:00Z',
    amount,
    desc: desc,
    paymentType: 'INSTALLMENT',
    billMonth: bill,
    inst: n,
    total: total,
    pd: pd,
  ),
  ignoredKeys: ignored,
);

void main() {
  test('banco que só manda a parcela atual: as outras entram previstas, uma por fatura', () {
    final p = projectedInstallments([parcel('a', 1, 4, '2026-12')], bills, today);
    expect(
      [for (final t in p) (t.tx.installmentNumber, t.billMonth, t.amount)],
      [(2, '2027-01', 100.0), (3, '2027-02', 100.0), (4, '2027-03', 100.0)],
    );
    expect(p.every((t) => t.tx.isProjected && t.kind == TxKind.expense && t.spend == 100), isTrue);
    expect(p.map((t) => t.id).toSet(), hasLength(3));
    expect(p.first.localDate, '2026-12-10'); // a data anda junto com a fatura
    expect(p.first.key, parcel('a', 1, 4, '2026-12').key); // mesma compra
  });

  test('banco que já manda as futuras: nada previsto', () {
    final txs = [for (var n = 1; n <= 4; n++) parcel('a$n', n, 4, monthAdd('2026-12', n - 1))];
    expect(projectedInstallments(txs, bills, today), isEmpty);
  });

  test('quando a real chega, a prevista some', () {
    final txs = [parcel('a1', 1, 4, '2026-12'), parcel('a2', 2, 4, '2027-01', amount: 99.99)];
    final p = projectedInstallments(txs, bills, today);
    expect(
      [for (final t in p) (t.tx.installmentNumber, t.billMonth, t.amount)],
      [
        (3, '2027-02', 99.99), // valor da última parcela conhecida
        (4, '2027-03', 99.99),
      ],
    );
  });

  test('fatura já fechada não ganha prevista; compra antiga e terminada não gera nada', () {
    // 1/3 na fatura de out: a 2/3 seria em nov (fechada), a 3/3 em dez (aberta)
    final p = projectedInstallments([parcel('a', 1, 3, '2026-10', pd: '2026-09-10T12:00:00Z')], bills, today);
    expect([for (final t in p) (t.tx.installmentNumber, t.billMonth)], [(3, '2026-12')]);
    expect(projectedInstallments([parcel('b', 2, 3, '2026-06')], bills, today), isEmpty);
  });

  test('"Não contar" na compra vale para as previstas', () {
    final first = parcel('a', 1, 3, '2026-12');
    final ignored = parcel('a', 1, 3, '2026-12', ignored: {first.key});
    final p = projectedInstallments([ignored], bills, today);
    expect(p.map((t) => (t.kind, t.spend)).toSet(), {(TxKind.ignored, 0.0)});
  });

  test('duas compras iguais no mesmo dia: cada uma projeta as suas', () {
    final p = projectedInstallments([parcel('a', 1, 2, '2026-12'), parcel('b', 1, 2, '2026-12')], bills, today);
    expect(p.map((t) => (t.id, t.billMonth)).toSet(), {('prevista:a:2', '2027-01'), ('prevista:b:2', '2027-01')});
  });

  test('descrição com o número da parcela é atualizada', () {
    final p = projectedInstallments([parcel('a', 1, 2, '2026-12', desc: 'Loja 1/2')], bills, today);
    expect(p.single.description, 'Loja 2/2');
  });

  test('entram na próxima fatura e não contam como cobrança de recorrente', () {
    final txs = [...fixture(), parcel('a', 1, 3, '2026-12')];
    final withP = [...txs, ...projectedInstallments(txs, bills, today)];
    final before = billView(txs, bills, '2027-01', today, includeCardEstimate: false);
    final after = billView(withP, bills, '2027-01', today, includeCardEstimate: false);
    expect(after.total, closeTo(before.total + 100, 0.001));
    expect(after.installmentsTotal, closeTo(before.installmentsTotal + 100, 0.001));
    const r = Recurring(
      id: 1,
      name: 'Loja',
      amount: 100,
      accountId: 'card',
      accountType: accountTypeCredit,
      matchText: 'Loja Parcelada',
    );
    expect(withP.where((t) => t.tx.isProjected).any((t) => matchesRecurring(t, r)), isFalse);
  });

  test('banco que muda a data da compra entre parcelas: não prevê de novo a que já veio', () {
    final txs = [
      parcel('a1', 1, 4, '2026-11', pd: '2026-10-24T12:00:00Z'),
      parcel('a2', 2, 4, '2026-12', pd: '2026-10-24T12:00:00Z'),
      parcel('a3', 3, 4, '2027-01', pd: '2026-10-23T12:00:00Z'),
      parcel('a4', 4, 4, '2027-02', pd: '2026-10-23T12:00:00Z'),
      // outra compra igual, de outro valor, que ainda não mandou as futuras
      parcel('b1', 1, 4, '2026-12', amount: 300, pd: '2026-10-23T12:00:00Z'),
    ];
    final p = projectedInstallments(txs, bills, today);
    expect(
      [for (final t in p) (t.id, t.billMonth)],
      [('prevista:b1:2', '2027-01'), ('prevista:b1:3', '2027-02'), ('prevista:b1:4', '2027-03')],
    );
  });

  test('duas compras iguais em faturas diferentes: a 2/4 de uma não esconde as parcelas da outra', () {
    // hoje 20/11, fatura aberta: dez. A 1/4 (nov), A 2/4 (dez) e B 1/4 (dez), todas de R\$ 100
    final txs = [
      parcel('a1', 1, 4, '2026-11', pd: '2026-10-05T12:00:00Z'),
      parcel('a2', 2, 4, '2026-12', pd: '2026-10-05T12:00:00Z'),
      parcel('b1', 1, 4, '2026-12', pd: '2026-11-05T12:00:00Z'),
    ];
    final p = projectedInstallments(txs, bills, today);
    expect(
      {for (final t in p) (t.id, t.billMonth)},
      {
        ('prevista:a2:3', '2027-01'),
        ('prevista:a2:4', '2027-02'),
        ('prevista:b1:2', '2027-01'),
        ('prevista:b1:3', '2027-02'),
        ('prevista:b1:4', '2027-03'),
      },
    );
  });

  test('1ª parcela com juros (diferença ≥ R\$ 1): não duplica a parcela que já veio', () {
    final txs = [parcel('a1', 1, 3, '2026-12', amount: 101.50), parcel('a2', 2, 3, '2027-01', amount: 100)];
    final p = projectedInstallments(txs, bills, today);
    expect([for (final t in p) (t.id, t.billMonth, t.amount)], [('prevista:a2:3', '2027-02', 100.0)]);
  });

  test('duas compras iguais no mesmo ciclo, só uma mandou a 2ª: a outra continua prevista', () {
    final txs = [
      parcel('a1', 1, 3, '2026-12'),
      parcel('b1', 1, 3, '2026-12', amount: 40),
      parcel('a2', 2, 3, '2027-01'),
    ];
    final p = projectedInstallments(txs, bills, today);
    expect(
      {for (final t in p) (t.id, t.billMonth)},
      {('prevista:a2:3', '2027-02'), ('prevista:b1:2', '2027-01'), ('prevista:b1:3', '2027-02')},
    );
  });
}
