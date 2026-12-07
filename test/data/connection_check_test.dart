// "Testar conexão" com a Pluggy simulada (dados sintéticos).
import 'package:controle_financeiro/data/connection_check.dart';
import 'package:controle_financeiro/data/pluggy_client.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pluggy_fake.dart';

void main() {
  test('testar conexão: status e avisos por banco; um banco com erro não derruba o outro', () async {
    final fake = FakePluggy({
      'GET /items/$itemA': (_) => json({
        'id': itemA,
        'status': 'UPDATED',
        'lastUpdatedAt': '2026-11-20T10:00:00Z',
        'connector': {'name': 'MeuPluggy'},
      }),
      'GET /items/$itemB': (_) => json({'message': 'Item not found'}, 404),
      'GET /accounts': (req) => json({
        'results': [
          {'id': 'a1', 'name': 'Banco Exemplo - IP', 'type': 'BANK'},
          {'id': 'a2', 'name': 'Cartão Exemplo Gold Internacional Plus', 'type': 'CREDIT'},
        ],
      }),
    });
    final res = await checkConnection(fake.pluggy(), [itemA, itemB], now: DateTime.parse('2026-11-20T15:00:00Z'));
    expect(res[0].ok, isTrue);
    expect(res[0].label, 'Banco Exemplo');
    expect(res[0].accounts, ['Conta · Banco Exemplo', 'Cartão Exemplo Gold Int…']);
    expect(res[0].warnings, isEmpty);
    expect(res[1].ok, isFalse);
    expect(res[1].error, contains('confira o Item ID')); // sem código HTTP na tela
    expect(res[1].label, 'Banco bbbbbbbb…');
  });

  test('testar conexão com credencial errada falha logo', () async {
    final fake = FakePluggy({});
    await expectLater(checkConnection(fake.pluggy(clientSecret: 'x'), [itemA]), throwsA(isA<PluggyException>()));
    expect(fake.calls, ['POST /auth']);
  });
}
