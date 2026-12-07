// Bancos simulados para os testes de tela (dados sintéticos).
import 'dart:convert';

import 'package:http/testing.dart';

import 'pluggy_fake.dart';

/// Um banco com conta corrente (dois gastos em dezembro) e o item desatualizado; o
/// /auth só aceita o secret "segredo".
final fakeHttp = MockClient((req) async {
  switch (req.url.path) {
    case '/auth':
      final ok = (jsonDecode(req.body) as Map<String, Object?>)['clientSecret'] == 'segredo';
      return ok ? json({'apiKey': 'k'}) : json({'message': 'invalid'}, 401);
    case '/items/$itemA':
      return json({'id': itemA, 'status': 'OUTDATED', 'executionStatus': 'ERROR'});
    case '/accounts':
      return json({
        'results': [
          {'id': 'a1', 'name': 'Banco Exemplo - IP', 'type': 'BANK'},
        ],
      });
    case '/v2/transactions':
      return json({
        'results': [
          {'id': 't1', 'date': '2026-12-01T12:00:00.000Z', 'description': 'Loja Exemplo', 'amount': -10},
          {'id': 't2', 'date': '2026-12-02T12:00:00.000Z', 'description': 'Mercado Exemplo', 'amount': -20},
        ],
      });
  }
  return json({'message': 'not found'}, 404);
});

Map<String, Object?> cardTx(String id, String date, num amount, String bill, {int? inst, int? total, String? pd}) => {
  'id': id,
  'date': '${date}T15:00:00.000Z',
  'description': inst == null ? 'Compra $id' : 'Notebook $inst/$total',
  'amount': amount,
  'creditCardMetadata': {
    'paymentType': inst == null ? 'SINGLE' : 'INSTALLMENT',
    'billForecastDate': bill,
    'installmentNumber': ?inst,
    'totalInstallments': ?total,
    'purchaseDate': ?pd,
  },
};

Map<String, Object?> bill(String id, String due, String closing, num total) => {
  'id': id,
  'dueDate': '${due}T00:00:00.000Z',
  'billClosingDate': '${closing}T00:00:00.000Z',
  'totalAmount': total,
};

/// Dois cartões: c1 fecha dia 1 e vence dia 8; c2 fecha dia 28 e vence dia 5.
final cardsHttp = MockClient((req) async {
  final account = req.url.queryParameters['accountId'];
  switch (req.url.path) {
    case '/auth':
      return json({'apiKey': 'k'});
    case '/items/$itemA':
      return json({'id': itemA, 'status': 'UPDATED', 'lastUpdatedAt': '2026-12-04T10:00:00.000Z'});
    case '/accounts':
      return json({
        'results': [
          {'id': 'c1', 'name': 'Cartão Exemplo', 'type': 'CREDIT'},
          {'id': 'c2', 'name': 'Cartão Outro', 'type': 'CREDIT'},
        ],
      });
    case '/v2/transactions':
      return json({
        'results': account == 'c1'
            ? [
                cardTx('y1', '2026-10-15', 300, '2026-11'),
                cardTx('x1', '2026-11-15', 200, '2026-12'),
                cardTx('x2', '2026-11-20', 100, '2026-12', inst: 2, total: 5),
                cardTx('x3', '2026-12-02', 50, '2027-01'),
                cardTx('x4', '2026-12-02', 100, '2027-01', inst: 3, total: 5),
              ]
            : [cardTx('z1', '2026-11-25', 80, '2026-12')],
      });
    case '/bills':
      return json({
        'results': account == 'c1'
            ? [bill('f1', '2026-11-08', '2026-11-01', 300), bill('f2', '2026-12-08', '2026-12-01', 300)]
            : [bill('g1', '2026-12-05', '2026-11-28', 80)],
      });
  }
  return json({'message': 'not found'}, 404);
});

/// Um cartão de banco que só manda cada parcela quando ela entra na fatura: a 1/10 de
/// uma compra na fatura de dez (fechada em 04/12); as outras ainda não vieram.
final onlyCurrentParcelHttp = MockClient((req) async {
  switch (req.url.path) {
    case '/auth':
      return json({'apiKey': 'k'});
    case '/items/$itemA':
      return json({'id': itemA, 'status': 'UPDATED', 'lastUpdatedAt': '2026-12-04T10:00:00.000Z'});
    case '/accounts':
      return json({
        'results': [
          {'id': 'c1', 'name': 'Cartão Exemplo', 'type': 'CREDIT'},
        ],
      });
    case '/v2/transactions':
      return json({
        'results': [cardTx('n1', '2026-11-18', 100, '2026-12', inst: 1, total: 10, pd: '2026-11-18T15:00:00.000Z')],
      });
    case '/bills':
      return json({
        'results': [bill('f1', '2026-11-08', '2026-11-01', 0), bill('f2', '2026-12-08', '2026-12-01', 100)],
      });
  }
  return json({'message': 'not found'}, 404);
});
