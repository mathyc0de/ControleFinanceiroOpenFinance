/// Cliente mínimo da API da Pluggy (somente leitura), chamado direto do aparelho.
///
/// Comportamento real da API (verificado em 2026-11-30):
/// - `GET /items` não existe: os itemId vêm da configuração do usuário.
/// - `GET /transactions` foi descontinuado; usamos `GET /v2/transactions`, que pagina
///   por cursor (`next` já é uma query string pronta) e devolve todo o histórico
///   disponível, incluindo parcelas futuras do cartão (PENDING, com
///   `creditCardMetadata.billForecastDate`).
/// - O Meu Pluggy não aceita refresh forçado: só lemos o que ele já atualizou.
/// - A `apiKey` expira (cerca de 2 h): num 401, autenticamos de novo uma vez.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../domain/domain.dart';
import 'pluggy_json.dart';

const String pluggyBaseUrl = 'https://api.pluggy.ai';

/// Falha ao falar com a Pluggy: `message` é para a pessoa; `detail` (rota, código
/// HTTP, resposta) vai só para o log de sincronização.
class PluggyException implements Exception {
  PluggyException(this.message, {this.statusCode, this.detail});

  final String message;
  final int? statusCode;
  final String? detail;

  /// A mensagem com o detalhe técnico, para o log.
  String get forLog => withTechnicalDetail(message, detail);

  @override
  String toString() => forLog;
}

/// O que cada rota busca, para as mensagens de erro.
String _what(String path) => switch (path) {
  '/accounts' => 'as contas',
  '/v2/transactions' => 'as transações',
  '/bills' => 'as faturas',
  _ => 'os dados do banco',
};

/// O cursor de transações passou do limite de páginas: `partial` tem o que foi lido.
class PluggyTruncatedException extends PluggyException {
  PluggyTruncatedException(super.message, this.partial, {super.detail});

  final List<Tx> partial;
}

typedef Sleep = Future<void> Function(Duration);

Future<void> _realSleep(Duration d) => Future<void>.delayed(d);

class PluggyClient {
  PluggyClient({
    required this.clientId,
    required this.clientSecret,
    http.Client? httpClient,
    this.baseUrl = pluggyBaseUrl,
    this.maxAttempts = 4,
    this.timeout = const Duration(seconds: 30),
    Sleep? sleep,
  }) : _http = httpClient ?? http.Client(),
       _sleep = sleep ?? _realSleep;

  final String clientId;
  final String clientSecret;
  final String baseUrl;
  final int maxAttempts;
  final Duration timeout;
  final http.Client _http;
  final Sleep _sleep;
  String? _apiKey;

  /// Máximo de páginas de transações por conta (proteção contra cursor em laço). Com
  /// 500 por página (o padrão e o máximo do /v2/transactions), são 100 mil transações.
  static const int maxPages = 200;

  /// Tamanho de página das listagens paginadas por número de página (/bills): o
  /// máximo da Pluggy, que hoje também é o padrão.
  static const int pageSize = 500;

  void close() => _http.close();

  /// Pede a `apiKey`. Instabilidade (429, 5xx, falha de rede) tem a mesma política de
  /// nova tentativa do `get`; só 400/401/403 dizem que a credencial foi recusada.
  Future<String> authenticate() async {
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final last = attempt == maxAttempts - 1;
      final http.Response resp;
      try {
        resp = await _http
            .post(
              Uri.parse('$baseUrl/auth'),
              headers: {'content-type': 'application/json'},
              body: jsonEncode({'clientId': clientId, 'clientSecret': clientSecret}),
            )
            .timeout(timeout);
      } on Exception {
        if (last) {
          throw PluggyException('Sem conexão com a Pluggy. Confira a internet e tente de novo.', detail: 'POST /auth');
        }
        await _sleep(_backoff(attempt));
        continue;
      }
      final code = resp.statusCode;
      if (code == 429 || code >= 500) {
        if (last) {
          throw PluggyException(
            'A Pluggy não respondeu. Tente de novo mais tarde.',
            statusCode: code,
            detail: 'POST /auth → HTTP $code',
          );
        }
        await _sleep(_backoff(attempt));
        continue;
      }
      if (code == 400 || code == 401 || code == 403) {
        throw PluggyException(credentialsRefusedMessage, statusCode: code, detail: 'POST /auth → HTTP $code');
      }
      if (code != 200) {
        throw PluggyException(
          'A Pluggy não aceitou a conexão agora. Tente de novo mais tarde.',
          statusCode: code,
          detail: 'POST /auth → HTTP $code',
        );
      }
      final key = _decode(resp)['apiKey'];
      if (key is! String || key.isEmpty) {
        throw PluggyException(
          'A Pluggy respondeu de um jeito inesperado. Tente de novo mais tarde.',
          detail: 'POST /auth sem apiKey',
        );
      }
      return _apiKey = key;
    }
    throw PluggyException('A Pluggy não respondeu. Tente de novo mais tarde.', detail: 'POST /auth');
  }

  Map<String, Object?> _decode(http.Response resp) {
    try {
      final body = jsonDecode(utf8.decode(resp.bodyBytes));
      return body is Map ? body.cast<String, Object?>() : {'results': body};
    } on FormatException {
      final text = utf8.decode(resp.bodyBytes, allowMalformed: true);
      return {'message': text.length > 200 ? text.substring(0, 200) : text};
    }
  }

  /// GET com retry (429, 5xx e falha de rede) e reautenticação num 401.
  Future<Map<String, Object?>> get(String path) async {
    final name = path.split('?').first;
    var reauthenticated = false;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final key = _apiKey ?? await authenticate();
      http.Response resp;
      try {
        resp = await _http.get(Uri.parse('$baseUrl$path'), headers: {'X-API-KEY': key}).timeout(timeout);
      } on Exception {
        if (attempt == maxAttempts - 1) {
          throw PluggyException('sem conexão com a Pluggy; confira a internet e tente de novo', detail: 'GET $name');
        }
        await _sleep(_backoff(attempt));
        continue;
      }
      final code = resp.statusCode;
      if (code == 401 && !reauthenticated) {
        reauthenticated = true;
        _apiKey = null;
        attempt--; // a reautenticação não gasta tentativa
        continue;
      }
      if (code == 429 || code >= 500) {
        if (attempt < maxAttempts - 1) await _sleep(_backoff(attempt));
        continue;
      }
      final body = _decode(resp);
      if (code != 200) {
        final msg = body['message'];
        final where = name.startsWith('/items/') ? '/items' : name;
        throw PluggyException(
          code == 404 && where == '/items'
              ? 'a Pluggy não encontrou este banco; confira o Item ID'
              : 'não foi possível buscar ${_what(where)} na Pluggy',
          statusCode: code,
          detail: 'GET $name → HTTP $code: ${msg is String && msg.isNotEmpty ? msg : 'erro'}',
        );
      }
      return body;
    }
    throw PluggyException(
      'a Pluggy não respondeu ao buscar ${_what(name.startsWith('/items/') ? '/items' : name)}; tente de novo mais tarde',
      detail: 'GET $name: sem resposta após $maxAttempts tentativas',
    );
  }

  Duration _backoff(int attempt) => Duration(milliseconds: 1000 * math.pow(2, attempt).toInt());

  /// A lista `results` de uma resposta 200. Sem ela (corpo que não é JSON, ou JSON sem
  /// a lista) é erro daquela chamada: virar lista vazia faria a conta parecer
  /// sincronizada sem nada e apagaria as pendentes dela.
  List<Map<String, Object?>> _results(String name, Map<String, Object?> body) {
    final r = body['results'];
    if (r is! List) {
      throw PluggyException(
        'a Pluggy mandou uma resposta inesperada ao buscar ${_what(name)}',
        detail: 'GET $name → resposta sem a lista de resultados',
      );
    }
    return [
      for (final e in r)
        if (e is Map) e.cast<String, Object?>(),
    ];
  }

  Future<PluggyItem> item(String itemId) async => normalizeItem(await get('/items/${Uri.encodeComponent(itemId)}'));

  Future<List<Account>> accounts(String itemId) async {
    final body = await get('/accounts?itemId=${Uri.encodeComponent(itemId)}');
    return [for (final a in _results('/accounts', body)) normalizeAccount(itemId, a)];
  }

  /// Todo o histórico da conta, percorrendo o cursor. Se o cursor não terminar em
  /// `maxPages` páginas, lança `PluggyTruncatedException` com o que já foi lido.
  Future<List<Tx>> transactions(Account account) async {
    final out = <Tx>[];
    var path = '/v2/transactions?accountId=${Uri.encodeComponent(account.id)}';
    for (var page = 0; page < maxPages; page++) {
      final data = await get(path);
      out.addAll(_results('/v2/transactions', data).map((t) => normalizePluggyTx(t, account)));
      final next = data['next'];
      if (next is! String || next.isEmpty) return out;
      path = '/v2/transactions${next.startsWith('?') ? next : '?$next'}';
    }
    final short = account.id.length > 8 ? account.id.substring(0, 8) : account.id;
    throw PluggyTruncatedException(
      'a lista de transações veio incompleta; ficaram só as ${out.length} primeiras',
      out,
      detail: 'GET /v2/transactions: a paginação não terminou em $maxPages páginas (conta $short…)',
    );
  }

  Future<List<Bill>> bills(String accountId) async {
    final body = await get('/bills?accountId=${Uri.encodeComponent(accountId)}&pageSize=$pageSize');
    return [for (final b in _results('/bills', body)) normalizeBill(accountId, b)];
  }
}
