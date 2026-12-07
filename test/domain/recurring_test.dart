// Recorrentes (#16) com dados sintéticos. O cartão da fixture fecha dia 1 e vence dia 8;
// em 20/11 a fatura de nov já fechou e a de dez está aberta.
import 'package:controle_financeiro/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixture.dart';

Matcher approx(double v, [double tol = 0.01]) => closeTo(v, tol);

const streaming = Recurring(
  id: 1,
  name: 'Streaming',
  amount: 30,
  accountId: 'card',
  accountType: accountTypeCredit,
  matchText: 'Streaming Plus',
);
const aluguel = Recurring(
  id: 2,
  name: 'Aluguel',
  amount: 1500,
  accountId: 'bank',
  accountType: accountTypeBank,
  matchText: 'imobiliária', // com acento; a transação vem sem
);

ClassifiedTx cardCharge(String id, double amount, String bill, {String desc = 'STREAMING PLUS*MENSAL'}) => classifyTx(
  tx(id, 'CREDIT', '${monthAdd(bill, -1)}-10T12:00:00Z', amount, desc: desc, paymentType: 'SINGLE', billMonth: bill),
);

void main() {
  final base = fixture();

  test('texto de reconhecimento: sem maiúsculas, acentos nem espaços extras', () {
    expect(foldText('  Música   ÁUDIO Ç '), 'musica audio c');
    expect(matchesRecurring(cardCharge('x', 30, '2026-12', desc: 'streaming   plus'), streaming), isTrue);
    expect(matchesRecurring(cardCharge('x', 30, '2026-12', desc: 'Outra loja'), streaming), isFalse);
    // outra conta não casa
    final other = classifyTx(
      tx('y', 'CREDIT', '2026-11-10T12:00:00Z', 30, accountId: 'card2', desc: 'Streaming Plus', billMonth: '2026-12'),
    );
    expect(matchesRecurring(other, streaming), isFalse);
    // o favorecido também serve
    final pix = base.firstWhere((t) => t.id == 'r3');
    expect(matchesRecurring(pix, aluguel), isTrue);
    expect(defaultMatchText(classifyTx(tx('z', 'CREDIT', '2026-11-01T12:00:00Z', 10, desc: 'Loja 2/5'))), 'Loja');
  });

  test('cartão: prevista sem a real entra em cada fatura aberta', () {
    final without = billView(base, bills, '2026-12', today);
    final dec = billView(base, bills, '2026-12', today, recurrings: [streaming]);
    expect(dec.predicted.map((r) => r.name), ['Streaming']);
    expect(dec.predictedTotal, 30);
    expect(dec.total, approx(without.total + 30));
    expect(billView(base, bills, '2027-01', today, recurrings: [streaming]).predictedTotal, 30);

    final fc = forecastMonth(base, bills, '2026-12', today, 5000, recurrings: [streaming]);
    final line = fc.lines.firstWhere((l) => l.label == 'Fatura do cartão — recorrentes previstas');
    expect([line.amount, line.estimate], [30, true]);
    expect(line.detail, contains('Streaming (R\$\u00a030,00)'));
    expect(fc.predicted.single.id, 1);
  });

  test('cartão: prevista + real não duplica', () {
    final txs = [...base, cardCharge('real', 30, '2026-12')];
    final without = billView(base, bills, '2026-12', today);
    final dec = billView(txs, bills, '2026-12', today, recurrings: [streaming]);
    expect(dec.predicted, isEmpty);
    expect(dec.total, approx(without.total + 30));
    expect(dec.items.list.map((t) => t.id), contains('real'));
    // a fatura seguinte continua com a prevista
    expect(billView(txs, bills, '2027-01', today, recurrings: [streaming]).predictedTotal, 30);
  });

  test('cartão: real com valor diferente vale o valor real', () {
    final txs = [...base, cardCharge('real', 34.9, '2026-12')];
    final without = billView(base, bills, '2026-12', today);
    final dec = billView(txs, bills, '2026-12', today, recurrings: [streaming]);
    expect(dec.predicted, isEmpty);
    expect(dec.total, approx(without.total + 34.9));
  });

  test('cartão: fatura fechada sem a real não tem prevista', () {
    final nov = billView(base, bills, '2026-11', today, recurrings: [streaming]);
    expect(nov.closed, isTrue);
    expect(nov.predicted, isEmpty);
    // em 02/12 a de dez fechou sem a real: some dela e continua na de jan
    expect(billView(base, bills, '2026-12', '2026-12-02', recurrings: [streaming]).predicted, isEmpty);
    expect(billView(base, bills, '2027-01', '2026-12-02', recurrings: [streaming]).predictedTotal, 30);
  });

  test('cartão: a real "Não contar" também conta como chegada', () {
    final real = cardCharge('real', 30, '2026-12').tx;
    final txs = [
      ...base,
      classifyTx(real, ignoredKeys: {itemKey(real)}),
    ];
    expect(billView(txs, bills, '2026-12', today, recurrings: [streaming]).predicted, isEmpty);
  });

  test('conta: prevista no mês sem a real; a real substitui; mês passado não tem', () {
    // nov: o aluguel (r3, dia 05) já saiu
    final nov = forecastMonth(base, bills, '2026-11', today, 5000, recurrings: [aluguel]);
    expect(nov.lines.where((l) => l.label == 'Conta — recorrentes previstas'), isEmpty);
    expect(nov.predicted, isEmpty);

    // sem o pagamento de nov: prevista
    final noRent = base.where((t) => t.id != 'r3').toList();
    final pending = forecastMonth(noRent, bills, '2026-11', today, 5000, recurrings: [aluguel]);
    final line = pending.lines.firstWhere((l) => l.label == 'Conta — recorrentes previstas');
    expect(line.amount, 1500);
    expect(line.detail, contains('ainda não saíram em nov/2026'));

    // valor real diferente: vale o real (na linha "já feitos")
    final higher = [...noRent, classifyTx(tx('r3b', 'BANK', '2026-11-06T12:00:00Z', -1620, desc: 'Pix|Imobiliária'))];
    final paid = forecastMonth(higher, bills, '2026-11', today, 5000, recurrings: [aluguel]);
    expect(paid.lines.where((l) => l.label == 'Conta — recorrentes previstas'), isEmpty);
    final done = paid.lines.firstWhere((l) => l.label == 'Gastos na conta já feitos').amount;
    final doneBefore = pending.lines.firstWhere((l) => l.label == 'Gastos na conta já feitos').amount;
    expect(done, approx(doneBefore + 1620));

    expect(pendingBankRecurrings(noRent, [aluguel], '2026-10', today), isEmpty); // mês acabou
  });

  test('conta: débito agendado (data depois de hoje) não cumpre a recorrente antes de sair', () {
    final txs = classifyAll([tx('ag', 'BANK', '2026-11-25T12:00:00Z', -80, desc: 'Aluguel', status: 'PENDING')]);
    const rent = Recurring(
      id: 9,
      name: 'Aluguel',
      amount: 80,
      accountId: 'bank',
      accountType: 'BANK',
      matchText: 'aluguel',
    );
    MonthForecast fc(String today) =>
        forecastMonth(txs, const [], '2026-11', today, 1000, includeBankOther: false, recurrings: [rent]);
    expect(fc(today).total, 80); // hoje (20/11): ainda prevista
    expect(fc(today).predicted.map((r) => r.id), [9]);
    expect(fc('2026-11-25').total, 80); // no dia: saiu, vale o real
    expect(fc('2026-11-25').predicted, isEmpty);
  });

  test('conta: mês futuro tem a prevista, e o aluguel sai da média (sem dupla contagem)', () {
    final plain = forecastMonth(base, bills, '2026-12', today, 5000);
    final withRec = forecastMonth(base, bills, '2026-12', today, 5000, recurrings: [aluguel]);
    double est(MonthForecast f) => f.lines.firstWhere((l) => l.label == 'Gastos na conta — estimativa').amount;
    expect(est(plain) - est(withRec), approx(1500));
    expect(withRec.lines.firstWhere((l) => l.label == 'Conta — recorrentes previstas').amount, 1500);
    expect(withRec.total, approx(plain.total)); // a estimativa vira prevista, sem somar duas vezes
  });

  test('por cartão: a prevista fica só no cartão dela', () {
    final txs = [
      ...base,
      classifyTx(
        tx('k1', 'CREDIT', '2026-11-10T12:00:00Z', 50, accountId: 'card2', paymentType: 'SINGLE', billMonth: '2026-12'),
      ),
    ];
    final byCard = billViewsByCard(txs, bills, '2026-12', today, recurrings: [streaming]);
    expect(byCard['card']!.predictedTotal, 30);
    expect(byCard['card2']!.predictedTotal, 0);
  });

  test('recorrente de conta que não existe mais fica parada', () {
    const orphan = Recurring(id: 3, name: 'X', amount: 10, accountId: 'old', accountType: '', matchText: 'x');
    expect(billView(base, bills, '2026-12', today, recurrings: [orphan]).predicted, isEmpty);
    expect(pendingBankRecurrings(base, [orphan], '2026-11', today), isEmpty);
  });

  test('estorno no cartão com o texto da recorrente não é a cobrança real', () {
    final txs = classifyAll([
      tx(
        'e',
        'CREDIT',
        '2026-11-12T12:00:00Z',
        -39.9,
        desc: 'Estorno Streaming X',
        paymentType: 'SINGLE',
        billMonth: '2026-12',
      ),
    ]);
    const rec = Recurring(
      id: 1,
      name: 'Streaming',
      amount: 39.9,
      accountId: 'card',
      accountType: 'CREDIT',
      matchText: 'streaming x',
    );
    final bv = billView(txs, bills, '2026-12', today, recurrings: [rec]);
    expect(bv.predicted.map((r) => r.id), [1]);
    expect(bv.total, approx(0)); // −39,90 do estorno + 39,90 previsto
  });

  test('formulário da recorrente: valida e mostra o que ela reconheceria', () {
    String? check({
      String name = 'Streaming',
      double? amount = 30,
      String? accountId = 'card',
      String match = 'stream',
    }) => validateRecurring(name: name, amount: amount, accountId: accountId, matchText: match);
    expect(check(), isNull);
    expect(check(name: '  '), 'Informe o nome.');
    expect(check(amount: null), 'Informe o valor, ex.: 39,90');
    expect(check(amount: 0), 'Informe o valor, ex.: 39,90');
    expect(check(accountId: null), 'Escolha o cartão ou a conta.');
    expect(check(match: ' ab  '), 'O texto de reconhecimento precisa de pelo menos 3 letras.');

    final txs = [...base, cardCharge('real', 30, '2026-12')];
    expect(recurringMatches(txs, 'card', 'streaming plus').map((t) => t.id), ['real']);
    expect(recurringMatches(txs, 'bank', 'streaming plus'), isEmpty); // outra conta
    expect(recurringMatches(txs, 'card', ''), isEmpty);
  });

  test('ledger: a recorrente que a transação cumpre', () {
    final real = cardCharge('real', 30, '2026-12');
    final ledger = Ledger(
      txs: [...base, real],
      bills: bills,
      accounts: const {},
      recurrings: const [aluguel, streaming],
    );
    expect(ledger.recurringOf(real)?.id, 1);
    expect(ledger.recurringOf(base.firstWhere((t) => t.id == 'd1')), isNull);
  });
}
