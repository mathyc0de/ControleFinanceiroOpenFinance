// Cliente da Pluggy com HTTP simulado (dados sintéticos).
import 'dart:convert';

import 'package:controle_financeiro/data/connection_check.dart';
import 'package:controle_financeiro/data/pluggy_client.dart';
import 'package:controle_financeiro/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const itemA = 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee';
const itemB = 'bbbbbbbb-bbbb-4ccc-8ddd-eeeeeeeeeeee';

http.Response json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

/// Servidor falso: conta as chamadas e responde por rota.
class FakePluggy {
  FakePluggy(this.routes);

  final Map<String, http.Response Function(http.Request)> routes;
  final List<String> calls = [];
  int authCount = 0;

  MockClient get client => MockClient((req) async {
    final key = '${req.method} ${req.url.path}';
    calls.add('$key${req.url.hasQuery ? '?${req.url.query}' : ''}');
    if (key == 'POST /auth') {
      authCount++;
      final body = jsonDecode(req.body) as Map<String, Object?>;
      if (body['clientSecret'] != 'segredo') return json({'message': 'invalid'}, 401);
      return json({'apiKey': 'key$authCount'});
    }
    final route = routes[key];
    return route == null ? json({'message': 'not found'}, 404) : route(req);
  });

  PluggyClient pluggy({String secret = 'segredo'}) =>
      PluggyClient(clientId: 'id', clientSecret: secret, httpClient: client, sleep: (_) async {});
}

void main() {
  test('autentica e manda a apiKey no header', () async {
    String? header;
    final fake = FakePluggy({
      'GET /items/$itemA': (req) {
        header = req.headers['X-API-KEY'];
        return json({'id': itemA, 'status': 'UPDATED'});
      },
    });
    final item = await fake.pluggy().item(itemA);
    expect(item.status, 'UPDATED');
    expect(header, 'key1');
    expect(fake.authCount, 1);
  });

  test('credencial recusada vira erro claro', () async {
    final fake = FakePluggy({});
    await expectLater(
      fake.pluggy(secret: 'errado').authenticate(),
      throwsA(
        isA<PluggyException>()
            .having((e) => e.statusCode, 'statusCode', 401)
            .having((e) => e.message, 'message', contains('Confira as credenciais')),
      ),
    );
  });

  test('429/5xx no /auth é instabilidade: tenta de novo, não é "credencial recusada"', () async {
    var calls = 0;
    final waits = <Duration>[];
    PluggyClient flaky(int Function(int call) status) => PluggyClient(
      clientId: 'id',
      clientSecret: 's',
      sleep: (d) async => waits.add(d),
      httpClient: MockClient((req) async {
        final code = status(++calls);
        return code == 200 ? json({'apiKey': 'k'}) : json({'message': 'busy'}, code);
      }),
    );
    expect(await flaky((n) => n == 1 ? 503 : (n == 2 ? 429 : 200)).authenticate(), 'k');
    expect([calls, waits.length], [3, 2]);

    calls = 0;
    await expectLater(
      flaky((_) => 503).authenticate(),
      throwsA(
        isA<PluggyException>()
            .having((e) => e.statusCode, 'statusCode', 503)
            .having((e) => e.message, 'message', isNot(contains('credenciais'))),
      ),
    );
    expect(calls, 4);

    calls = 0;
    await expectLater(
      flaky((_) => 401).authenticate(),
      throwsA(isA<PluggyException>().having((e) => e.statusCode, 'statusCode', 401)),
    );
    expect(calls, 1); // credencial recusada: sem nova tentativa
  });

  test('apiKey vencida (401): autentica de novo uma vez e repete', () async {
    final fake = FakePluggy({
      'GET /items/$itemA': (req) =>
          req.headers['X-API-KEY'] == 'key1' ? json({'message': 'expired'}, 401) : json({'status': 'UPDATED'}),
    });
    expect((await fake.pluggy().item(itemA)).status, 'UPDATED');
    expect(fake.authCount, 2);
  });

  test('401 de novo depois de reautenticar vira erro', () async {
    final fake = FakePluggy({
      'GET /items/$itemA': (_) => json({'message': 'nope'}, 401),
    });
    await expectLater(fake.pluggy().item(itemA), throwsA(isA<PluggyException>()));
    expect(fake.authCount, 2);
  });

  test('429 e 5xx: espera e tenta de novo', () async {
    var n = 0;
    final waits = <Duration>[];
    final fake = FakePluggy({
      'GET /bills': (_) => ++n < 3 ? json({'message': 'slow down'}, n == 1 ? 429 : 503) : json({'results': <Object>[]}),
    });
    final client = PluggyClient(
      clientId: 'id',
      clientSecret: 'segredo',
      httpClient: fake.client,
      sleep: (d) async => waits.add(d),
    );
    expect(await client.bills('card'), isEmpty);
    expect(waits, [const Duration(seconds: 1), const Duration(seconds: 2)]);
  });

  test('desiste depois de várias tentativas', () async {
    final fake = FakePluggy({
      'GET /bills': (_) => json({'message': 'down'}, 500),
    });
    await expectLater(
      fake.pluggy().bills('card'),
      throwsA(isA<PluggyException>().having((e) => e.message, 'message', contains('após várias tentativas'))),
    );
    expect(fake.calls.where((c) => c.startsWith('GET /bills')).length, 4);
  });

  test('falha de rede: tenta de novo e, no fim, diz que está sem conexão', () async {
    var n = 0;
    final flaky = MockClient((req) async {
      if (req.url.path == '/auth') return json({'apiKey': 'k'});
      if (++n == 1) throw http.ClientException('offline');
      return json({'results': <Object>[]});
    });
    final ok = PluggyClient(clientId: 'id', clientSecret: 's', httpClient: flaky, sleep: (_) async {});
    expect(await ok.bills('card'), isEmpty);

    final offline = MockClient((req) async => throw http.ClientException('offline'));
    final client = PluggyClient(clientId: 'id', clientSecret: 's', httpClient: offline, sleep: (_) async {});
    await expectLater(
      client.authenticate(),
      throwsA(isA<PluggyException>().having((e) => e.message, 'message', contains('Sem conexão'))),
    );
  });

  test('200 sem a lista de resultados é erro, não lista vazia', () async {
    final fake = FakePluggy({
      'GET /v2/transactions': (_) => http.Response('<html>manutenção</html>', 200),
      'GET /bills': (_) => json({'message': 'ok'}),
      'GET /accounts': (_) => json({'results': null}),
    });
    final p = fake.pluggy();
    Matcher noResults(String name) => throwsA(
      isA<PluggyException>().having((e) => e.message, 'message', 'Pluggy $name → resposta sem a lista de resultados.'),
    );
    await expectLater(p.transactions(const Account(id: 'card', type: 'CREDIT')), noResults('/v2/transactions'));
    await expectLater(p.bills('card'), noResults('/bills'));
    await expectLater(p.accounts(itemA), noResults('/accounts'));
  });

  test('erro 4xx traz a mensagem da Pluggy', () async {
    final fake = FakePluggy({
      'GET /items/$itemA': (_) => json({'message': 'Item not found'}, 404),
    });
    await expectLater(
      fake.pluggy().item(itemA),
      throwsA(
        isA<PluggyException>().having((e) => e.message, 'message', 'Pluggy /items/$itemA → HTTP 404: Item not found'),
      ),
    );
  });

  test('transações: percorre o cursor e normaliza (inclusive moeda estrangeira)', () async {
    final fake = FakePluggy({
      'GET /v2/transactions': (req) {
        final after = req.url.queryParameters['after'];
        if (after == null) {
          return json({
            'results': [
              {'id': 't1', 'date': '2026-11-10T12:00:00.000Z', 'description': 'Loja Exemplo', 'amount': 10},
            ],
            'next': '?accountId=card&after=c1',
          });
        }
        if (after == 'c1') {
          return json({
            'results': [
              {
                'id': 't2',
                'date': '2026-11-11T12:00:00.000Z',
                'description': 'Assinatura Exemplo',
                'amount': 20,
                'currencyCode': 'USD',
                'amountInAccountCurrency': 110.5,
                'creditCardMetadata': {'paymentType': 'SINGLE', 'billForecastDate': '2026-12'},
              },
            ],
            'next': null,
          });
        }
        return json({'message': 'bad cursor'}, 400);
      },
    });
    final txs = await fake.pluggy().transactions(const Account(id: 'card', type: 'CREDIT'));
    expect(txs.map((t) => t.id), ['t1', 't2']);
    expect(txs[1].amount, 110.5);
    expect(txs[1].billMonth, '2026-12');
    expect(txs.every((t) => t.accountType == 'CREDIT' && t.accountId == 'card'), isTrue);
    expect(fake.calls.where((c) => c.contains('transactions')), [
      'GET /v2/transactions?accountId=card',
      'GET /v2/transactions?accountId=card&after=c1',
    ]);
  });

  test('cursor que nunca termina é interrompido, com o que já foi lido', () async {
    var n = 0;
    final fake = FakePluggy({
      'GET /v2/transactions': (_) => json({
        'results': [
          {'id': 't${n++}', 'date': '2026-11-10T12:00:00.000Z', 'amount': 1},
        ],
        'next': '?accountId=card&after=x',
      }),
    });
    await expectLater(
      fake.pluggy().transactions(const Account(id: 'card', type: 'CREDIT')),
      throwsA(
        isA<PluggyTruncatedException>()
            .having((e) => e.message, 'message', contains('paginação'))
            .having((e) => e.partial.length, 'partial', PluggyClient.maxPages),
      ),
    );
    expect(fake.calls.where((c) => c.contains('transactions')).length, PluggyClient.maxPages);
  });

  test('contas e faturas normalizadas', () async {
    final fake = FakePluggy({
      'GET /accounts': (_) => json({
        'results': [
          {'id': 'acc', 'name': 'Conta Exemplo - IP', 'type': 'BANK', 'balance': 100},
        ],
      }),
      'GET /bills': (_) => json({
        'results': [
          {
            'id': 'b1',
            'dueDate': '2026-12-08T00:00:00.000Z',
            'billClosingDate': '2026-12-01T00:00:00.000Z',
            'totalAmount': 350,
          },
        ],
      }),
    });
    final c = fake.pluggy();
    final accs = await c.accounts(itemA);
    expect([accs.single.itemId, accs.single.balance], [itemA, 100]);
    final bills = await c.bills('card');
    expect([bills.single.accountId, bills.single.dueDate, bills.single.totalAmount], ['card', '2026-12-08', 350]);
    expect(fake.authCount, 1); // a apiKey é reaproveitada
    expect(fake.calls, contains('GET /bills?accountId=card&pageSize=500'));
  });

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
    expect(res[0].accounts, ['Conta · Banco Exemplo', 'Cartão · Cartão Exemplo Gold Int…']);
    expect(res[0].warnings, isEmpty);
    expect(res[1].ok, isFalse);
    expect(res[1].error, contains('HTTP 404'));
    expect(res[1].label, 'Banco bbbbbbbb…');
  });

  test('testar conexão com credencial errada falha logo', () async {
    final fake = FakePluggy({});
    await expectLater(checkConnection(fake.pluggy(secret: 'x'), [itemA]), throwsA(isA<PluggyException>()));
    expect(fake.calls, ['POST /auth']);
  });
}
