// Textos curtos das telas (dados sintéticos).
import 'package:controle_financeiro/domain/domain.dart';
import 'package:controle_financeiro/ui/format.dart';
import 'package:flutter_test/flutter_test.dart';

BillView _bill({required bool closed, String closeDate = ''}) => BillView(
  billMonth: '2026-12',
  closed: closed,
  closeDate: closeDate,
  installmentsTotal: 0,
  installmentsCount: 0,
  othersTotal: 0,
  launched: 0,
  total: 0,
  officialTotal: null,
  items: ItemGroup.of(const []),
);

void main() {
  test('datas', () {
    expect(shortDate('2026-12-13'), '13/12');
    expect(shortDate(''), '');
    expect(longMonthLabel('2026-03'), 'março de 2026');
    expect(shortDateTime(DateTime(2026, 12, 4, 18, 5)), '04/12/2026 18:05');
    final now = DateTime(2026, 12, 4, 20);
    expect(relativeDateTime(DateTime(2026, 12, 4, 18, 5), now), 'hoje às 18:05');
    expect(relativeDateTime(DateTime(2026, 12, 3, 23, 59), now), 'ontem às 23:59');
    expect(relativeDateTime(DateTime(2026, 11, 30, 8), now), 'em 30/11 às 08:00');
    expect(relativeDateTime(DateTime(2025, 12, 31, 8), now), 'em 31/12/2025 às 08:00');
    expect(monthName('2026-03'), 'março');
    expect(capitalized('março'), 'Março');
  });

  test('valores', () {
    expect(plainAmount(5000.5), '5.000,50');
    expect(plainAmount(-12), '-12,00');
    expect(
      [compactBrl(800), compactBrl(1234), compactBrl(15000), compactBrl(-2500)],
      ['800', '1,2 mil', '15 mil', '-2,5 mil'],
    );
    expect(compactBrl(5000), '5 mil');
    // passos redondos para o eixo (antes: 2,3/4,7/7,0 mil)
    expect([niceStep(7000), niceStep(4700), niceStep(380), niceStep(10000), niceStep(0)], [2000, 2000, 100, 2500, 250]);
  });

  test('estado da fatura', () {
    expect(billStatus(_bill(closed: true, closeDate: '2026-12-01')), 'fechada em 01/12');
    expect(billStatus(_bill(closed: false, closeDate: '2026-12-28')), 'aberta, fecha em 28/12');
    expect(billStatus(_bill(closed: false)), '');
  });

  test('parcela', () {
    ClassifiedTx card({int? n, int? total, String paymentType = 'INSTALLMENT'}) => classifyTx(
      Tx(
        id: 'x',
        accountId: 'card',
        accountType: accountTypeCredit,
        dateIso: '2026-11-10T12:00:00Z',
        amount: 100,
        description: 'Loja Exemplo',
        paymentType: paymentType,
        billMonth: '2026-12',
        installmentNumber: n,
        totalInstallments: total,
      ),
    );
    expect(installmentLabel(card(n: 2, total: 10)), 'parcela 2/10');
    expect(installmentLabel(card(n: 2)), 'parcela 2/?');
    expect(installmentLabel(card(paymentType: 'SINGLE')), isNull);
  });
}
