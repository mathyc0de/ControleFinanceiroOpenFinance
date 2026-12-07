// Pluggy simulada para os testes (dados sintéticos).
import 'dart:convert';

import 'package:controle_financeiro/data/pluggy_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const itemA = 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee';
const itemB = 'bbbbbbbb-bbbb-4ccc-8ddd-eeeeeeeeeeee';

/// Resposta JSON (UTF-8) com o status dado.
http.Response json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

typedef Route = http.Response Function(http.Request req);

/// Pluggy falsa e mutável. Por padrão simula dois bancos (`itemA` com conta e cartão,
/// `itemB` só com conta) a partir dos mapas abaixo, que cada teste ajusta. Uma rota em
/// [routes] ('GET /bills') responde no lugar da simulação. Registra as chamadas.
class FakePluggy {
  FakePluggy([Map<String, Route>? routes]) : routes = {...?routes};

  final Map<String, Route> routes;

  /// O /auth só aceita este secret; cada autenticação devolve uma apiKey nova (key1, key2…).
  String secret = 'segredo';
  final Map<String, String> itemStatus = {itemA: 'UPDATED', itemB: 'UPDATED'};
  final Map<String, List<Map<String, Object?>>> accounts = {
    itemA: [
      {'id': 'contaA', 'name': 'Banco A - IP', 'type': 'BANK'},
      {'id': 'cartaoA', 'name': 'Cartão A', 'type': 'CREDIT', 'balance': 0},
    ],
    itemB: [
      {'id': 'contaB', 'name': 'Banco B - IP', 'type': 'BANK'},
    ],
  };
  final Map<String, List<Map<String, Object?>>> txs = {'contaA': [], 'cartaoA': [], 'contaB': []};
  final Map<String, List<Map<String, Object?>>> bills = {'cartaoA': []};

  /// Ids de item ou de conta que respondem com erro 500.
  final Set<String> failing = {};

  /// Ids de conta que respondem 200 sem a lista `results`.
  final Set<String> noResults = {};

  /// 'GET /bills?accountId=x', na ordem.
  final List<String> calls = [];
  int authCount = 0;

  MockClient get client => MockClient((req) async {
    final key = '${req.method} ${req.url.path}';
    calls.add('$key${req.url.hasQuery ? '?${req.url.query}' : ''}');
    if (key == 'POST /auth') {
      authCount++;
      final ok = (jsonDecode(req.body) as Map<String, Object?>)['clientSecret'] == secret;
      return ok ? json({'apiKey': 'key$authCount'}) : json({'message': 'invalid'}, 401);
    }
    final route = routes[key];
    return route != null ? route(req) : _simulated(req);
  });

  http.Response _simulated(http.Request req) {
    final q = req.url.queryParameters;
    final path = req.url.path;
    final target = path.startsWith('/items/') ? path.substring(7) : (q['itemId'] ?? q['accountId'] ?? '');
    if (failing.contains(target)) return json({'message': 'fora do ar'}, 500);
    if (noResults.contains(target)) return json({'message': 'ok'});
    if (path.startsWith('/items/')) {
      return json({'id': target, 'status': itemStatus[target], 'lastUpdatedAt': '2026-12-03T10:00:00.000Z'});
    }
    return switch (path) {
      '/accounts' => json({'results': accounts[target] ?? []}),
      '/v2/transactions' => json({'results': txs[target] ?? []}),
      '/bills' => json({'results': bills[target] ?? []}),
      _ => json({'message': 'not found'}, 404),
    };
  }

  /// Cliente que fala com esta Pluggy, sem esperar entre as tentativas.
  PluggyClient pluggy({String clientSecret = 'segredo'}) =>
      PluggyClient(clientId: 'id', clientSecret: clientSecret, httpClient: client, sleep: (_) async {});
}
