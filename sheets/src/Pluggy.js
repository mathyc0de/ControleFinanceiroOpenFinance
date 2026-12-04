/**
 * Cliente mínimo da API da Pluggy (somente leitura) via UrlFetchApp.
 *
 * Comportamento real da API (verificado em 2026-11-30):
 * - `GET /items` não existe: os itemId vêm da configuração do usuário.
 * - `GET /transactions` foi descontinuado; usamos `GET /v2/transactions`, que pagina
 *   por cursor (`next` já é uma query string pronta) e devolve todo o histórico
 *   disponível, incluindo parcelas futuras do cartão (PENDING, com
 *   `creditCardMetadata.billForecastDate`).
 * - O Meu Pluggy não aceita refresh forçado: só lemos o que ele já atualizou.
 */

var PLUGGY_BASE_URL = 'https://api.pluggy.ai';

function PluggyClient(clientId, clientSecret) {
  this.clientId = clientId;
  this.clientSecret = clientSecret;
  this.apiKey = null;
}

PluggyClient.prototype.authenticate = function () {
  var resp = UrlFetchApp.fetch(PLUGGY_BASE_URL + '/auth', {
    method: 'post',
    contentType: 'application/json',
    payload: JSON.stringify({ clientId: this.clientId, clientSecret: this.clientSecret }),
    muteHttpExceptions: true,
  });
  var code = resp.getResponseCode();
  if (code !== 200) {
    throw new Error('A Pluggy recusou o Client ID/Secret (HTTP ' + code + '). Confira as credenciais.');
  }
  this.apiKey = JSON.parse(resp.getContentText()).apiKey;
  return this.apiKey;
};

PluggyClient.prototype.get = function (path) {
  if (!this.apiKey) this.authenticate();
  for (var attempt = 0; attempt < 4; attempt++) {
    var resp = UrlFetchApp.fetch(PLUGGY_BASE_URL + path, {
      method: 'get',
      headers: { 'X-API-KEY': this.apiKey },
      muteHttpExceptions: true,
    });
    var code = resp.getResponseCode();
    if (code === 429 || code >= 500) {
      Utilities.sleep(1000 * Math.pow(2, attempt));
      continue;
    }
    var body;
    try {
      body = JSON.parse(resp.getContentText());
    } catch (e) {
      body = { message: resp.getContentText().slice(0, 200) };
    }
    if (code !== 200) {
      throw new Error('Pluggy ' + path.split('?')[0] + ' → HTTP ' + code + ': ' + (body.message || 'erro'));
    }
    return body;
  }
  throw new Error('Pluggy ' + path.split('?')[0] + ' não respondeu após várias tentativas.');
};

PluggyClient.prototype.item = function (itemId) {
  return this.get('/items/' + encodeURIComponent(itemId));
};

PluggyClient.prototype.accounts = function (itemId) {
  return this.get('/accounts?itemId=' + encodeURIComponent(itemId)).results || [];
};

PluggyClient.prototype.transactions = function (accountId) {
  var out = [];
  var path = '/v2/transactions?accountId=' + encodeURIComponent(accountId);
  for (var page = 0; page < 200; page++) {
    var data = this.get(path);
    out = out.concat(data.results || []);
    if (!data.next) return out;
    path = '/v2/transactions' + data.next;  // "?accountId=...&after=..."
  }
  throw new Error('Paginação de transações não terminou (conta ' + accountId.slice(0, 8) + '…).');
};

PluggyClient.prototype.bills = function (accountId) {
  return this.get('/bills?accountId=' + encodeURIComponent(accountId)).results || [];
};
