// JSON da Pluggy → modelos do domínio (dados sintéticos).
import 'package:controle_financeiro/data/pluggy_json.dart';
import 'package:controle_financeiro/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
}
