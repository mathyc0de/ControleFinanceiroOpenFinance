/**
 * Pontos de entrada: menu, gatilhos (onOpen/onEdit/tempo), sync e configuração.
 *
 * Credenciais da Pluggy ficam em PropertiesService.getUserProperties(): por usuário
 * e por cópia da planilha, nunca em células e nunca devolvidas ao navegador.
 */

var PROP = { CLIENT_ID: 'PLUGGY_CLIENT_ID', SECRET: 'PLUGGY_CLIENT_SECRET', ITEMS: 'PLUGGY_ITEM_IDS' };
var MENU_TITLE = '💸 Finanças';
var SYNC_HANDLER = 'syncAgendado';

// ------------------------------------------------------------------ gatilhos simples

function onOpen() {
  SpreadsheetApp.getUi().createMenu(MENU_TITLE)
    .addItem('Configurar credenciais da Pluggy…', 'abrirConfiguracao')
    .addItem('Sincronizar agora', 'sincronizarAgora')
    .addItem('Recalcular previsão e resumo', 'recalcular')
    .addItem('Preparar / atualizar planilha', 'prepararPlanilha')
    .addSeparator()
    .addItem('Ativar atualização automática (2x por dia)', 'ativarAtualizacaoAutomatica')
    .addItem('Desativar atualização automática', 'desativarAtualizacaoAutomatica')
    .addSeparator()
    .addItem('Remover minhas credenciais desta planilha', 'removerCredenciais')
    .addToUi();
  try {
    var ss = SpreadsheetApp.getActive();
    var created = ensureSheets(ss);
    if (created.length) {
      renderAll(ss);
      if (created.indexOf(SHEET.START) >= 0) ss.setActiveSheet(ss.getSheetByName(SHEET.START));
    }
  } catch (err) {
    console.warn('onOpen: ' + err);
    SpreadsheetApp.getActive().toast('Erro ao preparar a planilha: ' + err.message, MENU_TITLE, 15);
  }
}

/** Recalcula ao mudar mês, salário, opções, "Aplicar marcações" ou "Minha categoria" (sem rede). */
function onEdit(e) {
  if (!e || !e.range) return;
  try {
    var ss = e.source || SpreadsheetApp.getActive();
    var sh = e.range.getSheet();
    var name = sh.getName();
    var r = e.range;
    if (name === SHEET.FORECAST) {
      if ([NAMED.MONTH, NAMED.SALARY, NAMED.CARD_ESTIMATE, NAMED.BANK_OTHER].some(function (n) { return touches_(r, ss.getRangeByName(n)); })) {
        applyMarksAndRender_(ss);
      } else if (touches_(r, sh.getRange(FC.APPLY))) {
        if (sh.getRange(FC.APPLY).getValue() === true) applyMarksAndRender_(ss);
      } else if (r.getColumn() <= 6 && r.getLastColumn() >= 6 && r.getLastRow() >= FC.ITEM_ROW) {
        // marcação em lote: só sinaliza (a linha já fica riscada pela formatação condicional)
        sh.getRange(FC.APPLY_LABEL).setValue(FC.APPLY_PENDING);
      }
    } else if (name === SHEET.INVOICES) {
      if (touches_(r, sh.getRange(FT.APPLY))) {
        if (sh.getRange(FT.APPLY).getValue() === true) applyMarksAndRender_(ss);
      } else if (r.getLastRow() >= FT.ITEM_ROW && FT.BLOCKS.some(function (c0) {
        return r.getColumn() <= c0 + 5 && r.getLastColumn() >= c0 + 5;
      })) {
        sh.getRange(FT.APPLY_LABEL).setValue(FC.APPLY_PENDING);
      }
    } else if (name === SHEET.SUMMARY) {
      if (touches_(r, ss.getRangeByName(NAMED.SUMMARY_MONTH))) renderSummary_(ss, loadData_(ss), todayLocal());
    } else if (name === SHEET.TX) {
      var c = TX_COL.USER_CATEGORY;
      if (r.getColumn() <= c && r.getLastColumn() >= c && r.getLastRow() >= 2) {
        var first = Math.max(2, r.getRow());
        refreshKindForRows_(sh, first, r.getLastRow() - first + 1);
        var data = loadData_(ss);
        var today = todayLocal();
        renderForecast_(ss, data, today);
        renderInvoices_(ss, data, today);
        renderSummary_(ss, data, today);
      }
    }
  } catch (err) {
    console.warn('onEdit: ' + err);
    SpreadsheetApp.getActive().toast('Erro ao recalcular: ' + err.message, MENU_TITLE, 15);
  }
}

/** Marcações "É de outra pessoa?" das listas (Previsão e Faturas): { itemKey: [bool, ...] }. */
function readListMarks_(ss) {
  var marks = {};
  var add = function (rows) {
    rows.forEach(function (v) {
      if (v[1]) (marks[String(v[1])] = marks[String(v[1])] || []).push(v[0] === true);
    });
  };
  var fc = ss.getSheetByName(SHEET.FORECAST);
  if (fc) add(fc.getRange(FC.ITEM_ROW, 6, FC.ITEM_MAX, 2).getValues());
  var inv = ss.getSheetByName(SHEET.INVOICES);
  if (inv) {
    FT.BLOCKS.forEach(function (c0) { add(inv.getRange(FT.ITEM_ROW, c0 + 5, FT.ITEM_MAX, 2).getValues()); });
  }
  return marks;
}

/**
 * Aplica as marcações pendentes da lista (em lote) e recalcula a Previsão. O Resumo
 * (com gráficos, mais lento) só é refeito se alguma marcação mudou de fato.
 */
function applyMarksAndRender_(ss) {
  var today = todayLocal();
  var res = applyThirdPartyMarks_(ss, readListMarks_(ss));
  var data = { txs: res.txs, bills: readBills_(ss) };
  renderForecast_(ss, data, today);
  renderInvoices_(ss, data, today);
  if (res.changed) renderSummary_(ss, data, today);
  return res.changed;
}

function touches_(a, b) {
  if (!b || a.getSheet().getSheetId() !== b.getSheet().getSheetId()) return false;
  return a.getRow() <= b.getLastRow() && a.getLastRow() >= b.getRow() &&
    a.getColumn() <= b.getLastColumn() && a.getLastColumn() >= b.getColumn();
}

// ------------------------------------------------------------------ menu

/** Monta as abas que faltarem e conserta layouts antigos (com autorização completa). */
function prepararPlanilha() {
  var ss = SpreadsheetApp.getActive();
  var created = ensureSheets(ss);
  renderAll(ss);
  ss.toast(created.length ? 'Planilha preparada: ' + created.join(', ') + '.' : 'Planilha atualizada.',
    MENU_TITLE, 8);
}

function recalcular() {
  var ss = SpreadsheetApp.getActive();
  renderAll(ss);
  ss.toast('Previsão e resumo recalculados.', MENU_TITLE, 5);
}

function sincronizarAgora() {
  var ss = SpreadsheetApp.getActive();
  var ui = SpreadsheetApp.getUi();
  var creds = getCredentials_();
  if (!creds) {
    ui.alert('Configure suas credenciais da Pluggy primeiro (veja a aba "Como começar").');
    abrirConfiguracao();
    return;
  }
  ss.toast('Buscando dados na Pluggy…', MENU_TITLE, 120);
  try {
    var res = runSync_(creds);
    ss.toast(syncSummary_(res), MENU_TITLE, 10);
    if (res.errors.length) ui.alert('Sincronização com avisos', res.errors.join('\n'), ui.ButtonSet.OK);
  } catch (err) {
    ss.toast('', MENU_TITLE, 1);
    ui.alert('Não foi possível sincronizar', String(err.message || err), ui.ButtonSet.OK);
  }
}

/** Gatilho de tempo. Erros sobem para o Apps Script avisar o dono por e-mail. */
function syncAgendado() {
  var creds = getCredentials_();
  if (!creds) return;
  var res = runSync_(creds);
  if (res.status === 'error') throw new Error('Sincronização falhou: ' + res.errors.join(' | '));
}

function ativarAtualizacaoAutomatica(silent) {
  if (!getCredentials_()) {
    if (silent !== true) SpreadsheetApp.getUi().alert('Configure suas credenciais da Pluggy primeiro.');
    return;
  }
  removeSyncTriggers_();
  ScriptApp.newTrigger(SYNC_HANDLER).timeBased().everyHours(12).create();
  if (silent !== true) {
    SpreadsheetApp.getActive().toast('Atualização automática ativada (a cada 12 horas).', MENU_TITLE, 8);
  }
}

function desativarAtualizacaoAutomatica(silent) {
  removeSyncTriggers_();
  if (silent !== true) SpreadsheetApp.getActive().toast('Atualização automática desativada.', MENU_TITLE, 8);
}

function removerCredenciais() {
  var ui = SpreadsheetApp.getUi();
  var ok = ui.alert('Remover credenciais',
    'Apagar seu Client ID, Secret e Item IDs desta planilha e desativar a atualização automática? ' +
    'As transações já importadas continuam na planilha.', ui.ButtonSet.YES_NO);
  if (ok !== ui.Button.YES) return;
  var p = PropertiesService.getUserProperties();
  [PROP.CLIENT_ID, PROP.SECRET, PROP.ITEMS].forEach(function (k) { p.deleteProperty(k); });
  removeSyncTriggers_();
  SpreadsheetApp.getActive().toast('Credenciais removidas.', MENU_TITLE, 8);
}

function removeSyncTriggers_() {
  ScriptApp.getProjectTriggers().forEach(function (t) {
    if (t.getHandlerFunction() === SYNC_HANDLER) ScriptApp.deleteTrigger(t);
  });
}

function hasSyncTrigger_() {
  return ScriptApp.getProjectTriggers().some(function (t) { return t.getHandlerFunction() === SYNC_HANDLER; });
}

// ------------------------------------------------------------------ sync

function getCredentials_() {
  var p = PropertiesService.getUserProperties();
  var clientId = p.getProperty(PROP.CLIENT_ID);
  var secret = p.getProperty(PROP.SECRET);
  var items = parseItemIds(p.getProperty(PROP.ITEMS));
  if (!clientId || !secret || !items.length) return null;
  return { clientId: clientId, clientSecret: secret, itemIds: items };
}

function syncSummary_(res) {
  var s = res.status === 'ok' ? 'Sincronizado' : res.status === 'partial' ? 'Sincronizado com avisos' : 'Falhou';
  return s + ': ' + res.transactions + ' transações de ' + res.accounts + ' contas.';
}

function runSync_(creds) {
  var lock = LockService.getDocumentLock();
  if (!lock.tryLock(30 * 1000)) throw new Error('Já existe uma sincronização em andamento. Tente de novo em instantes.');
  try {
    var ss = SpreadsheetApp.getActive();
    ensureSheets(ss);
    var started = new Date().toISOString();
    var client = new PluggyClient(creds.clientId, creds.clientSecret);
    client.authenticate();  // credencial errada: falha logo, sem mexer na planilha
    var stats = { items: {}, transactions: 0, accounts: 0 };
    var errors = [];
    var fetched = [];
    var accounts = [];
    var bills = [];
    var synced = {};
    var nowIso = new Date().toISOString();
    creds.itemIds.forEach(function (itemId) {
      var label = 'Banco ' + itemId.slice(0, 8) + '…';
      try {
        var item = client.item(itemId);
        var accs = client.accounts(itemId);
        label = bankLabel(itemId, item, accs);
        var warnings = itemWarnings(item, accs.length, nowIso);
        warnings.forEach(function (w) { errors.push(label + ': ' + w + '.'); });
        stats.items[itemId] = { status: item.status, lastUpdatedAt: item.lastUpdatedAt,
          connector: (item.connector || {}).name || '', label: label, accounts: accs.length };
        accs.forEach(function (a) {
          // uma conta com erro não derruba as outras do mesmo banco
          try {
            var txs = client.transactions(a.id);
            accountWarnings(a, txs.length).forEach(function (w) {
              errors.push(label + ', ' + accountLabel_(a.type, a.name) + ': ' + w + '.');
            });
            if (a.type === 'CREDIT') {
              try {
                client.bills(a.id).forEach(function (b) { bills.push(normalizeBill(a.id, b)); });
              } catch (e) {
                errors.push('Faturas do cartão ' + (a.name || '') + ': ' + e.message);
              }
            }
            accounts.push(normalizeAccount(itemId, a));
            txs.forEach(function (t) { fetched.push(normalizePluggyTx(t, a)); });
            synced[a.id] = true;
            stats.transactions += txs.length;
            stats.accounts += 1;
          } catch (e) {
            errors.push(label + ', conta ' + accountLabel_(a.type, a.name) + ': ' + e.message);
          }
        });
      } catch (e) {
        errors.push(label + ': ' + e.message);
      }
    });

    var status = !errors.length ? 'ok' : stats.accounts ? 'partial' : 'error';
    if (stats.accounts) {
      var accountsById = writeAccounts_(ss, accounts);
      var merged = mergeTransactions(readTransactions_(ss), fetched, synced);
      writeTransactions_(ss, merged, accountsById);
      writeBills_(ss, mergeBills(readBills_(ss), bills));
    }
    appendLog_(ss, { startedAt: started, finishedAt: new Date().toISOString(), status: status,
      transactions: stats.transactions, errors: errors.join(' | '), items: JSON.stringify(stats.items) });
    SpreadsheetApp.flush();
    renderAll(ss);
    return { status: status, errors: errors, transactions: stats.transactions, accounts: stats.accounts,
      items: stats.items };
  } finally {
    lock.releaseLock();
  }
}

// ------------------------------------------------------------------ diálogo de configuração

function abrirConfiguracao() {
  var html = HtmlService.createHtmlOutputFromFile('Config').setWidth(560).setHeight(660);
  SpreadsheetApp.getUi().showModalDialog(html, 'Configurar Pluggy');
}

/** Para o diálogo: nunca devolve o secret. */
function obterConfiguracao() {
  var p = PropertiesService.getUserProperties();
  return {
    clientId: p.getProperty(PROP.CLIENT_ID) || '',
    hasSecret: !!p.getProperty(PROP.SECRET),
    itemIds: parseItemIds(p.getProperty(PROP.ITEMS)).join('\n'),
    autoSync: hasSyncTrigger_(),
  };
}

function credsFromForm_(form) {
  var saved = PropertiesService.getUserProperties();
  var clientId = String(form.clientId || '').trim();
  var secret = String(form.clientSecret || '').trim() || saved.getProperty(PROP.SECRET) || '';
  var itemIds = parseItemIds(form.itemIds);
  if (!clientId) throw new Error('Informe o Client ID.');
  if (!secret) throw new Error('Informe o Client Secret.');
  if (!itemIds.length) throw new Error('Informe pelo menos um Item ID.');
  var bad = invalidItemIds(itemIds);
  if (bad.length) {
    throw new Error('Item ID inválido: ' + bad.join(', ') + ' (formato: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx).');
  }
  return { clientId: clientId, clientSecret: secret, itemIds: itemIds };
}

function testarConexao(form) {
  var creds = credsFromForm_(form);
  var client = new PluggyClient(creds.clientId, creds.clientSecret);
  client.authenticate();
  return creds.itemIds.map(function (id) {
    try {
      var item = client.item(id);
      var accs = client.accounts(id);
      return {
        itemId: id, ok: true, connector: bankLabel(id, item, accs), status: item.status,
        lastUpdatedAt: item.lastUpdatedAt || '',
        accounts: accs.map(function (a) { return accountLabel_(a.type, a.name); }),
        warnings: itemWarnings(item, accs.length, new Date().toISOString()),
      };
    } catch (e) {
      return { itemId: id, ok: false, error: e.message };
    }
  });
}

function salvarConfiguracao(form) {
  var creds = credsFromForm_(form);
  new PluggyClient(creds.clientId, creds.clientSecret).authenticate();  // valida antes de salvar
  var props = {};
  props[PROP.CLIENT_ID] = creds.clientId;
  props[PROP.SECRET] = creds.clientSecret;
  props[PROP.ITEMS] = creds.itemIds.join(',');
  PropertiesService.getUserProperties().setProperties(props);
  if (form.autoSync) ativarAtualizacaoAutomatica(true);
  else desativarAtualizacaoAutomatica(true);
  var res = runSync_(creds);
  return { summary: syncSummary_(res), errors: res.errors, status: res.status };
}
