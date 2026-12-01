/**
 * Leitura e escrita dos dados nas abas. As abas "_contas", "_faturas" e "_sync" ficam
 * ocultas; "Transações" é visível e tem colunas técnicas ocultas à direita.
 */

var SHEET = {
  START: 'Como começar',
  FORECAST: 'Previsão',
  INVOICES: 'Faturas',
  SUMMARY: 'Resumo',
  TX: 'Transações',
  RECURRING: 'Recorrentes',  // aba removida; nome mantido só para limpar planilhas antigas
  ACCOUNTS: '_contas',
  BILLS: '_faturas',
  LOG: '_sync',
};

var CURRENCY_FMT = '"R$" #,##0.00;[Red]-"R$" #,##0.00';
var DATE_FMT = 'dd/mm/yyyy';

// Colunas da aba Transações (1-based). 1–11 visíveis; 12–20 técnicas (ocultas).
var TX_HEADERS = ['Data', 'Descrição', 'Valor', 'Conta', 'Categoria', 'Minha categoria', 'Tipo',
  'Status', 'Fatura', 'Parcela', 'Favorecido',
  'id', 'accountId', 'accountType', 'amount', 'pluggyCategory', 'paymentType', 'dateIso',
  'installmentNumber', 'totalInstallments', 'purchaseDate'];
var TX_VISIBLE = 11;
var TX_NCOLS = TX_HEADERS.length;
var TX_COL = { USER_CATEGORY: 6, KIND: 7 };
var TX_TEXT_COLS = ['B', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M', 'N', 'P', 'Q', 'R', 'U'];

var KIND_LABEL = { expense: 'gasto', income: 'entrada', internal: 'interna', thirdparty: 'de outra pessoa' };
var STATUS_LABEL = { POSTED: 'Lançada', PENDING: 'Pendente' };

var ACCOUNT_HEADERS = ['id', 'itemId', 'name', 'type', 'subtype', 'balance', 'creditLimit',
  'availableCredit', 'balanceDueDate'];
var BILL_HEADERS = ['id', 'accountId', 'dueDate', 'closingDate', 'totalAmount', 'minimumPayment'];
var LOG_HEADERS = ['startedAt', 'finishedAt', 'status', 'transactions', 'errors', 'items'];

function sheet_(ss, name) {
  var sh = ss.getSheetByName(name);
  if (!sh) throw new Error('Aba "' + name + '" não encontrada. Use o menu 💸 Finanças → Recalcular.');
  return sh;
}

function ensureRowCount_(sh, rows) {
  var max = sh.getMaxRows();
  if (max < rows) sh.insertRowsAfter(max, rows - max);
}

// ------------------------------------------------------------------ transações

function accountLabel_(type, name) {
  var short = String(name || '').split(' - ')[0].trim();
  if (short.length > 24) short = short.slice(0, 23) + '…';
  return (type === 'CREDIT' ? 'Cartão' : 'Conta') + (short ? ' · ' + short : '');
}

function txToRow_(t, accountsById) {
  var acc = accountsById[t.accountId] || {};
  var d = t.localDate;
  var isCard = t.accountType === 'CREDIT';
  return [
    new Date(Number(d.slice(0, 4)), Number(d.slice(5, 7)) - 1, Number(d.slice(8, 10))),
    t.description,
    isCard ? -t.amount : t.amount,  // na planilha: saída negativa, entrada positiva
    accountLabel_(t.accountType, acc.name),
    categoryPt(t.pluggyCategory),
    t.userCategory || '',
    KIND_LABEL[t.kind] || t.kind,
    STATUS_LABEL[t.status] || t.status,
    t.billMonth || '',
    t.installmentNumber ? t.installmentNumber + '/' + t.totalInstallments : '',
    t.counterparty,
    t.id, t.accountId, t.accountType, t.amount, t.pluggyCategory || '', t.paymentType || '',
    t.dateIso, t.installmentNumber || '', t.totalInstallments || '', t.purchaseDate || '',
  ];
}

function rowToTx_(row) {
  var statusLabel = String(row[7]);
  var status = statusLabel === 'Pendente' ? 'PENDING' : statusLabel === 'Lançada' ? 'POSTED' : statusLabel;
  return {
    id: String(row[11]),
    accountId: String(row[12]),
    accountType: String(row[13]),
    dateIso: String(row[17]),
    description: String(row[1]),
    amount: Number(row[14]),
    status: status,
    pluggyCategory: String(row[15] || ''),
    userCategory: String(row[5] || '').trim(),
    paymentType: String(row[16] || ''),
    billMonth: String(row[8] || ''),
    installmentNumber: row[18] === '' ? '' : Number(row[18]),
    totalInstallments: row[19] === '' ? '' : Number(row[19]),
    counterparty: String(row[10] || ''),
    purchaseDate: String(row[20] || ''),
  };
}

function readTransactions_(ss) {
  var sh = sheet_(ss, SHEET.TX);
  var last = sh.getLastRow();
  if (last < 2) return [];
  return sh.getRange(2, 1, last - 1, TX_NCOLS).getValues()
    .filter(function (r) { return r[11] && r[17]; })
    .map(rowToTx_);
}

function categoryRule_() {
  return SpreadsheetApp.newDataValidation()
    .requireValueInList(userCategoryOptions(), true)
    .setAllowInvalid(true)  // o usuário pode digitar uma categoria nova
    .setHelpText('Escolha ou digite uma categoria. "' + INTERNAL_USER_CATEGORY +
      '" tira a transação dos gastos.')
    .build();
}

function writeTransactions_(ss, txs, accountsById) {
  var sh = sheet_(ss, SHEET.TX);
  var rows = classifyAll(txs).map(function (t) { return txToRow_(t, accountsById); });
  var n = rows.length;
  ensureRowCount_(sh, n + 1);
  var filter = sh.getFilter();  // remove antes de limpar: filtro esconde linhas
  if (filter) filter.remove();
  var last = sh.getLastRow();
  if (last > 1) sh.getRange(2, 1, last - 1, TX_NCOLS).clearContent();
  if (!n) return;
  // formatos ANTES de escrever: texto como "2026-12" e "2/10" não pode virar data
  sh.getRangeList(TX_TEXT_COLS.map(function (c) { return c + '2:' + c + (n + 1); }))
    .setNumberFormat('@');
  sh.getRange(2, 1, n, 1).setNumberFormat(DATE_FMT);
  sh.getRange(2, 3, n, 1).setNumberFormat(CURRENCY_FMT);
  sh.getRange(2, 1, n, TX_NCOLS).setValues(rows);
  sh.getRange(2, TX_COL.USER_CATEGORY, n, 1).setDataValidation(categoryRule_());
  // o filtro cobre TODAS as colunas: ordenar por ele move a linha inteira, inclusive
  // as colunas técnicas ocultas (senão os dados desalinhariam)
  sh.getRange(1, 1, n + 1, TX_NCOLS).createFilter();
}

/** Recalcula a coluna "Tipo" das linhas editadas (após mudar "Minha categoria"). */
function refreshKindForRows_(sh, firstRow, numRows) {
  var values = sh.getRange(firstRow, 1, numRows, TX_NCOLS).getValues();
  var kinds = values.map(function (row) {
    if (!row[11] || !row[17]) return [row[TX_COL.KIND - 1]];
    var t = classifyTx(rowToTx_(row));
    return [KIND_LABEL[t.kind] || t.kind];
  });
  sh.getRange(firstRow, TX_COL.KIND, numRows, 1).setValues(kinds);
}

/**
 * Aplica marcações "De outra pessoa" num passo só. `marks` = { itemKey: [bool, ...] }
 * (a mesma compra pode aparecer em várias listas: Previsão e Faturas). Vale o valor
 * que difere do estado salvo — é o que o usuário mudou; os demais são só reflexo.
 * Numa compra parcelada a chave cobre TODAS as parcelas; senão, só a transação.
 * Desmarcar só limpa o que estava com essa categoria. Lê a aba Transações uma vez e
 * grava "Minha categoria" + "Tipo" de uma vez. Devolve { changed, txs } já reclassificadas.
 */
function applyThirdPartyMarks_(ss, marks) {
  var sh = sheet_(ss, SHEET.TX);
  var last = sh.getLastRow();
  if (last < 2) return { changed: 0, txs: [] };
  var values = sh.getRange(2, 1, last - 1, TX_NCOLS).getValues();
  var parsed = values.map(function (row) { return row[11] && row[17] ? rowToTx_(row) : null; });
  var stored = {};
  parsed.forEach(function (tx) {
    if (!tx) return;
    var k = itemKey(tx);
    if (marks[k] && stored[k] === undefined) stored[k] = tx.userCategory === THIRD_PARTY_USER_CATEGORY;
  });
  var desired = {};
  Object.keys(marks).forEach(function (k) {
    if (stored[k] === undefined) return;
    var vals = [].concat(marks[k]);
    var change = vals.filter(function (v) { return v !== stored[k]; });
    desired[k] = change.length ? change[0] : stored[k];
  });
  var changed = 0;
  var txs = [];
  var out = values.map(function (row, i) {
    var cur = String(row[TX_COL.USER_CATEGORY - 1] || '');
    var tx = parsed[i];
    if (!tx) return [cur, row[TX_COL.KIND - 1]];
    var want = desired[itemKey(tx)];
    var next = cur;
    if (want === true) next = THIRD_PARTY_USER_CATEGORY;
    else if (want === false && cur === THIRD_PARTY_USER_CATEGORY) next = '';
    if (next !== cur) changed++;
    tx.userCategory = next;
    var c = classifyTx(tx);
    txs.push(c);
    return [next, KIND_LABEL[c.kind] || c.kind];
  });
  if (changed) sh.getRange(2, TX_COL.USER_CATEGORY, out.length, 2).setValues(out);
  return { changed: changed, txs: txs };
}

// ------------------------------------------------------------------ tabelas ocultas

function readTable_(ss, name, headers) {
  var sh = ss.getSheetByName(name);
  if (!sh || sh.getLastRow() < 2) return [];
  return sh.getRange(2, 1, sh.getLastRow() - 1, headers.length).getValues().map(function (r) {
    var o = {};
    headers.forEach(function (h, i) { o[h] = r[i]; });
    return o;
  });
}

function writeTable_(ss, name, headers, objects) {
  var sh = sheet_(ss, name);
  sh.clearContents();
  var rows = [headers].concat(objects.map(function (o) {
    return headers.map(function (h) { return o[h] === undefined || o[h] === null ? '' : o[h]; });
  }));
  ensureRowCount_(sh, rows.length);
  var range = sh.getRange(1, 1, rows.length, headers.length);
  range.setNumberFormat('@');  // datas "YYYY-MM-DD" ficam como texto
  range.setValues(rows.map(function (r) { return r.map(function (v) { return String(v); }); }));
}

function readAccounts_(ss) {
  return readTable_(ss, SHEET.ACCOUNTS, ACCOUNT_HEADERS).map(function (a) {
    a.balance = Number(a.balance) || 0;
    return a;
  });
}

function writeAccounts_(ss, accounts) {
  var byId = {};
  readAccounts_(ss).forEach(function (a) { byId[a.id] = a; });
  accounts.forEach(function (a) { byId[a.id] = a; });
  var all = Object.keys(byId).map(function (k) { return byId[k]; });
  writeTable_(ss, SHEET.ACCOUNTS, ACCOUNT_HEADERS, all);
  return byId;
}

function readBills_(ss) {
  return readTable_(ss, SHEET.BILLS, BILL_HEADERS).map(function (b) {
    return {
      id: String(b.id), accountId: String(b.accountId), dueDate: String(b.dueDate),
      closingDate: String(b.closingDate), totalAmount: Number(b.totalAmount) || 0,
      minimumPayment: Number(b.minimumPayment) || 0,
    };
  }).filter(function (b) { return b.dueDate && b.closingDate; });
}

function writeBills_(ss, bills) {
  writeTable_(ss, SHEET.BILLS, BILL_HEADERS, bills);
}

function appendLog_(ss, entry) {
  var sh = sheet_(ss, SHEET.LOG);
  if (sh.getLastRow() === 0) sh.appendRow(LOG_HEADERS);
  var row = LOG_HEADERS.map(function (h) { return entry[h] === undefined ? '' : String(entry[h]); });
  sh.getRange(sh.getLastRow() + 1, 1, 1, row.length).setNumberFormat('@').setValues([row]);
  var extra = sh.getLastRow() - 101;
  if (extra > 0) sh.deleteRows(2, extra);  // guarda as 100 últimas
}

function lastLog_(ss) {
  var sh = ss.getSheetByName(SHEET.LOG);
  if (!sh || sh.getLastRow() < 2) return null;
  var r = sh.getRange(sh.getLastRow(), 1, 1, LOG_HEADERS.length).getValues()[0];
  var o = {};
  LOG_HEADERS.forEach(function (h, i) { o[h] = r[i]; });
  return o;
}
