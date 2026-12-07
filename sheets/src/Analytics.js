/**
 * Lógica pura (sem serviços do Apps Script): normalização, classificação,
 * previsão do mês e métricas. Porte de finance/analytics.py (v1 em Python).
 *
 * Testada em Node: `npm test` em sheets/. Mantenha este arquivo livre de
 * SpreadsheetApp, UrlFetchApp etc. para continuar testável.
 *
 * Convenções:
 * - `spend` > 0 é dinheiro saindo (gasto); estorno no cartão entra como `spend` negativo.
 * - Na conta corrente a Pluggy manda débito negativo; no cartão, compra positiva.
 * - Movimentação interna (pagamento de fatura, Pix para si mesmo, aplicação) não é
 *   gasto: contá-la duplicaria a fatura do cartão.
 */

var INTERNAL_CATEGORIES = [
  'Credit card payment', 'Same person transfer', 'Transfer - Internal',
  'Investments', 'Proceeds interests and dividends', 'Fixed income',
];
var INTERNAL_PREFIXES = ['Pagamento de fatura', 'Pagamento recebido', 'Aplicação', 'Resgate'];
/** Categoria que o usuário escolhe em "Minha categoria" para tirar algo dos gastos. */
var INTERNAL_USER_CATEGORY = 'Transferência interna';
/** Compra feita para outra pessoa, que reembolsa: está na fatura, mas não é gasto seu. */
var THIRD_PARTY_USER_CATEGORY = 'De outra pessoa';
/** Brasil sem horário de verão desde 2019: UTC−3 fixo. */
var BRT_OFFSET_MS = 3 * 3600 * 1000;
var MONTH_NAMES = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];

var CATEGORY_PT = {
  'Groceries': 'Supermercado', 'Eating out': 'Restaurantes', 'Food and drinks': 'Alimentação',
  'Services': 'Serviços', 'Gas stations': 'Combustível', 'Vehicle maintenance': 'Manutenção do carro',
  'Shopping': 'Compras', 'Online shopping': 'Compras online', 'Leisure': 'Lazer',
  'Tax on financial operations': 'IOF', 'Transfers': 'Transferências',
  'Transfer - PIX': 'Pix', 'Electronics': 'Eletrônicos', 'Clothing': 'Roupas',
  'Wellness and fitness': 'Bem-estar', 'Gyms and fitness centers': 'Academia',
  'Digital services': 'Serviços digitais', 'Pharmacy': 'Farmácia',
  'Interests charged': 'Juros', 'Late payment and overdraft costs': 'Multas e atraso',
  'Houseware': 'Casa', 'Telecommunications': 'Telecom', 'Mobile': 'Celular',
  'Bank fees': 'Tarifas bancárias', 'Pet supplies and vet': 'Pet',
  'Taxi and ride-hailing': 'Transporte por app', 'Parking': 'Estacionamento',
  'Loans and financing': 'Empréstimos', 'Electricity': 'Energia', 'Travel': 'Viagem',
  'Gambling': 'Apostas', 'Automotive': 'Automotivo', 'Cashback': 'Cashback',
  'Health': 'Saúde', 'Education': 'Educação', 'Rent': 'Aluguel', 'Water': 'Água',
  'Streaming': 'Streaming', 'Insurance': 'Seguros', 'Salary': 'Salário',
  'Same person transfer': 'Transferência entre contas suas',
  'Credit card payment': 'Pagamento de fatura', 'Investments': 'Investimentos',
  'Transfer - Internal': 'Transferência interna',
};

/** Categorias oferecidas na lista de "Minha categoria" (o usuário pode digitar outras). */
function userCategoryOptions() {
  var seen = {};
  var out = [INTERNAL_USER_CATEGORY, THIRD_PARTY_USER_CATEGORY];
  seen[INTERNAL_USER_CATEGORY] = true;
  seen[THIRD_PARTY_USER_CATEGORY] = true;
  Object.keys(CATEGORY_PT).forEach(function (k) {
    var v = CATEGORY_PT[k];
    if (!seen[v]) { seen[v] = true; out.push(v); }
  });
  return out.sort(function (a, b) { return a.localeCompare(b, 'pt-BR'); });
}

function categoryPt(category) {
  if (!category) return 'Sem categoria';
  return CATEGORY_PT[category] || category;
}

// ------------------------------------------------------------------ utilitários

function pad2(n) { return (n < 10 ? '0' : '') + n; }

function round2(x) { return Math.round((x + (x >= 0 ? 1 : -1) * 1e-9) * 100) / 100; }

function sum(list, fn) {
  var s = 0;
  for (var i = 0; i < list.length; i++) s += fn ? fn(list[i]) : list[i];
  return s;
}

/** "R$ 1.234,56" */
function brl(v) {
  var parts = Math.abs(v).toFixed(2).split('.');
  var intPart = parts[0].replace(/\B(?=(\d{3})+(?!\d))/g, '.');
  return (v < 0 ? '-R$ ' : 'R$ ') + intPart + ',' + parts[1];
}

/** Data local (YYYY-MM-DD, horário de Brasília) de um instante ISO/UTC. */
function localDateOf(iso) {
  return new Date(Date.parse(iso) - BRT_OFFSET_MS).toISOString().slice(0, 10);
}

function todayLocal(now) {
  return localDateOf((now || new Date()).toISOString());
}

function monthOf(dateStr) { return String(dateStr).slice(0, 7); }

function monthAdd(month, n) {
  var y = Number(month.slice(0, 4));
  var m = Number(month.slice(5, 7)) - 1 + n;
  y += Math.floor(m / 12);
  m = ((m % 12) + 12) % 12;
  return y + '-' + pad2(m + 1);
}

function daysInMonth(month) {
  return new Date(Date.UTC(Number(month.slice(0, 4)), Number(month.slice(5, 7)), 0)).getUTCDate();
}

function dayNumber(dateStr) {
  return Date.UTC(Number(dateStr.slice(0, 4)), Number(dateStr.slice(5, 7)) - 1,
    Number(dateStr.slice(8, 10))) / 86400000;
}

/** "2026-12" -> "dez/2026" */
function monthLabel(month) {
  return MONTH_NAMES[Number(month.slice(5, 7)) - 1] + '/' + month.slice(0, 4);
}

/** "dez/2026" -> "2026-12" (aceita também "2026-12"); null se inválido. */
function parseMonthLabel(label) {
  var s = String(label || '').trim().toLowerCase();
  if (/^\d{4}-\d{2}$/.test(s)) return s;
  var m = /^([a-zç]{3})\/(\d{4})$/.exec(s);
  if (!m) return null;
  var idx = MONTH_NAMES.indexOf(m[1]);
  return idx < 0 ? null : m[2] + '-' + pad2(idx + 1);
}

var UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** Aceita itemId separados por vírgula, espaço, ponto e vírgula ou quebra de linha. */
function parseItemIds(text) {
  var seen = {};
  return String(text || '').split(/[\s,;]+/).map(function (s) { return s.trim(); })
    .filter(function (s) {
      if (!s || seen[s]) return false;
      seen[s] = true;
      return true;
    });
}

function invalidItemIds(ids) {
  return ids.filter(function (id) { return !UUID_RE.test(id); });
}

// ------------------------------------------------------------------ normalização (Pluggy)

function counterpartyOf(t) {
  var merchant = t.merchant || {};
  if (merchant.businessName || merchant.name) return merchant.businessName || merchant.name;
  var desc = t.description || '';
  // Nubank: "Transferência enviada pelo Pix|FULANO DE TAL"
  var i = desc.indexOf('|');
  if (i >= 0) return desc.slice(i + 1).trim();
  return desc.trim();
}

/** Transação crua da Pluggy -> registro armazenado na aba de transações. */
function normalizePluggyTx(t, account) {
  var cc = t.creditCardMetadata || {};
  return {
    id: t.id,
    accountId: account.id,
    accountType: account.type,
    dateIso: t.date,
    description: t.description || '',
    amount: amountInAccountCurrency(t),
    status: t.status || 'POSTED',
    pluggyCategory: t.category || '',
    userCategory: '',
    paymentType: cc.paymentType || '',
    billMonth: cc.billForecastDate || '',
    installmentNumber: cc.installmentNumber || '',
    totalInstallments: cc.totalInstallments || '',
    purchaseDate: cc.purchaseDate || '',
    counterparty: counterpartyOf(t),
  };
}

/**
 * Valor na moeda da conta. Numa compra em moeda estrangeira, `amount` vem na moeda
 * da compra (ex.: 20 com currencyCode USD) e o valor em reais que vai para a fatura
 * vem em `amountInAccountCurrency`.
 */
function amountInAccountCurrency(t) {
  var converted = t.amountInAccountCurrency;
  if (converted !== null && converted !== undefined && converted !== '' && isFinite(Number(converted))) {
    return Number(converted);
  }
  return Number(t.amount);
}

/** "Loja X 2/10" -> "Loja X" */
function baseDescription(desc) {
  return String(desc || '').replace(/\s*\d{1,2}\/\d{1,2}\s*$/, '').trim();
}

/**
 * Identifica a compra parcelada (igual em todas as parcelas dela). Não usa o valor:
 * a primeira parcela costuma ter centavos de arredondamento diferentes.
 */
function purchaseKey(t) {
  if (t.paymentType !== 'INSTALLMENT') return '';
  var base = baseDescription(t.description).toLowerCase();
  if (t.purchaseDate) {
    return [t.accountId, String(t.purchaseDate).slice(0, 10), t.totalInstallments, base].join('|');
  }
  return [t.accountId, base, t.totalInstallments, Math.round(Math.abs(Number(t.amount)))].join('|');
}

function normalizeBill(accountId, b) {
  return {
    id: b.id,
    accountId: accountId,
    dueDate: String(b.dueDate || '').slice(0, 10),
    closingDate: String(b.billClosingDate || '').slice(0, 10),
    totalAmount: Number(b.totalAmount || 0),
    minimumPayment: Number(b.minimumPaymentAmount || 0),
  };
}

/**
 * Nome do banco para avisos: o da conta corrente (o do cartão costuma ser o produto,
 * ex. "Platinum"), senão o de qualquer conta, senão o do conector, senão o início do itemId.
 */
function bankLabel(itemId, item, accounts) {
  var named = (accounts || []).filter(function (a) { return a && a.name; });
  var acc = named.filter(function (a) { return a.type === 'BANK'; })[0] || named[0];
  if (acc) return String(acc.name).split(' - ')[0].trim();
  var conn = ((item || {}).connector || {}).name;
  if (conn && conn !== 'MeuPluggy') return conn;
  return 'Banco ' + String(itemId).slice(0, 8) + '…';
}

var ITEM_STALE_DAYS = 3;

/**
 * Problemas de um item que deixariam o banco sem dados (ou com dados velhos) sem
 * nenhum erro de HTTP: status ruim, última atualização falhou, nenhuma conta
 * compartilhada, consentimento vencido, dados parados há dias.
 */
function itemWarnings(item, accountCount, nowIso) {
  item = item || {};
  var out = [];
  var status = item.status || '';
  var detail = (item.error && (item.error.message || item.error.code)) || item.executionStatus || '';
  if (status === 'OUTDATED') {
    out.push('a última atualização no Meu Pluggy falhou' + (detail ? ' (' + detail + ')' : '') +
      '; os dados podem estar desatualizados');
  } else if (status && status !== 'UPDATED' && status !== 'UPDATING') {
    out.push('está com status ' + status + (detail ? ' (' + detail + ')' : '') +
      ' no Meu Pluggy (pode precisar renovar o consentimento)');
  }
  var now = new Date(nowIso).getTime();
  if (item.consentExpiresAt && new Date(item.consentExpiresAt).getTime() < now) {
    out.push('o consentimento venceu em ' + String(item.consentExpiresAt).slice(0, 10) + '; renove no Meu Pluggy');
  }
  if (accountCount === 0) {
    out.push('nenhuma conta compartilhada; confira no Meu Pluggy se o banco está conectado e autorizado');
  }
  if (item.lastUpdatedAt && status === 'UPDATED') {
    var days = (now - new Date(item.lastUpdatedAt).getTime()) / 86400000;
    if (days > ITEM_STALE_DAYS) {
      out.push('sem atualização no Meu Pluggy desde ' + String(item.lastUpdatedAt).slice(0, 10));
    }
  }
  return out;
}

/**
 * Cartão com limite usado e nenhuma transação: a instituição não está repassando os
 * lançamentos pelo Open Finance (visto com um cartão real: saldo > 0, zero transações e zero faturas).
 */
function accountWarnings(a, txCount) {
  if (a && a.type === 'CREDIT' && txCount === 0 && Number(a.balance) > 0) {
    return ['o banco informa ' + brl(Number(a.balance)) + ' de limite usado, mas não enviou nenhuma compra ' +
      'pelo Open Finance; os itens deste cartão não aparecem nas faturas'];
  }
  return [];
}

function normalizeAccount(itemId, a) {
  var cd = a.creditData || {};
  return {
    id: a.id, itemId: itemId, name: a.name || '', type: a.type || '', subtype: a.subtype || '',
    balance: Number(a.balance || 0), creditLimit: cd.creditLimit || '',
    availableCredit: cd.availableCreditLimit || '', balanceDueDate: cd.balanceDueDate || '',
  };
}

/**
 * Junta o que veio da Pluggy com o que já está na planilha:
 * - preserva "Minha categoria" (nunca sobrescrita pelo sync);
 * - mantém histórico antigo que a Pluggy não devolve mais;
 * - remove pendentes que sumiram da origem (canceladas/substituídas), mas só das
 *   contas que sincronizaram agora (se um banco falhou, nada dele é apagado).
 */
function mergeTransactions(existing, fetched, syncedAccountIds) {
  var userCat = {};
  existing.forEach(function (r) { if (r.userCategory) userCat[r.id] = r.userCategory; });
  var seen = {};
  var out = [];
  fetched.forEach(function (r) {
    seen[r.id] = true;
    var copy = Object.assign({}, r);
    copy.userCategory = userCat[r.id] || r.userCategory || '';
    out.push(copy);
  });
  existing.forEach(function (r) {
    if (seen[r.id]) return;
    if (syncedAccountIds[r.accountId] && r.status === 'PENDING') return;
    out.push(r);
  });
  out.sort(function (a, b) { return a.dateIso < b.dateIso ? 1 : a.dateIso > b.dateIso ? -1 : 0; });
  return out;
}

/** Mescla faturas por id (a Pluggy só devolve as ~12 últimas). */
function mergeBills(existing, fetched) {
  var byId = {};
  existing.forEach(function (b) { byId[b.id] = b; });
  fetched.forEach(function (b) { byId[b.id] = b; });
  return Object.keys(byId).map(function (k) { return byId[k]; })
    .sort(function (a, b) { return a.dueDate < b.dueDate ? 1 : -1; });
}

// ------------------------------------------------------------------ classificação

/**
 * Crédito no cartão que é o pagamento da fatura, não um estorno. Alguns bancos mandam
 * "PAGAMENTO ON LINE", "Pagamento PIX" etc. com uma categoria qualquer (ex.: "Shopping");
 * contá-lo como estorno abateria a fatura seguinte inteira.
 */
function isCardBillPayment(desc) {
  return String(desc || '').replace(/^\s+/, '').toLowerCase().indexOf('pagamento') === 0;
}

function classifyTx(r) {
  var desc = r.description || '';
  var userCat = String(r.userCategory || '').trim();
  var category = userCat || r.pluggyCategory || '';
  var internal;
  var thirdParty = userCat === THIRD_PARTY_USER_CATEGORY;
  var isCard = r.accountType === 'CREDIT';
  if (userCat) {
    internal = userCat === INTERNAL_USER_CATEGORY;  // a escolha do usuário vence
  } else {
    internal = INTERNAL_CATEGORIES.indexOf(category) >= 0 ||
      INTERNAL_PREFIXES.some(function (p) { return desc.indexOf(p) === 0; }) ||
      (isCard && r.amount < 0 && isCardBillPayment(desc));
  }
  var spend = 0;
  var kind = 'income';
  if (isCard) { spend = r.amount; kind = 'expense'; }            // compra (+) e estorno (−)
  else if (r.amount < 0) { spend = -r.amount; kind = 'expense'; } // débito na conta
  if (internal) { kind = 'internal'; spend = 0; }
  if (thirdParty) { kind = 'thirdparty'; spend = 0; }
  var local = localDateOf(r.dateIso);
  var out = Object.assign({}, r);
  out.category = category;
  out.categoryPt = categoryPt(category);
  out.kind = kind;
  out.spend = spend;
  out.localDate = local;
  out.month = local.slice(0, 7);
  out.counterparty = String(r.counterparty || desc).trim();
  return out;
}

function classifyAll(rows) { return rows.map(classifyTx); }

// ------------------------------------------------------------------ ciclo do cartão

function closingDate(month, closingDay) {
  return month + '-' + pad2(Math.min(closingDay, daysInMonth(month)));
}

function makeCycle(closingDay, closingOffset) {
  return {
    closingDay: closingDay,
    closingOffset: closingOffset,
    /** Data de fechamento da fatura que vence em `billMonth`. */
    close: function (billMonth) {
      return closingDate(monthAdd(billMonth, closingOffset), closingDay);
    },
    /** Primeira fatura que ainda não fechou. */
    openBillMonth: function (today) {
      var m = monthAdd(monthOf(today), -1);
      while (this.close(m) <= today) m = monthAdd(m, 1);
      return m;
    },
    remainingFraction: function (billMonth, today) {
      var start = this.close(monthAdd(billMonth, -1));
      var end = this.close(billMonth);
      if (today >= end) return 0;
      var total = dayNumber(end) - dayNumber(start);
      var left = dayNumber(end) - dayNumber(today > start ? today : start);
      return total ? Math.max(0, Math.min(1, left / total)) : 0;
    },
  };
}

function cycleFromBills(bills) {
  if (!bills.length) return makeCycle(1, 0);
  var last = bills.reduce(function (a, b) { return b.dueDate > a.dueDate ? b : a; });
  var close = last.closingDate;
  var due = last.dueDate;
  var offset = (Number(close.slice(0, 4)) - Number(due.slice(0, 4))) * 12 +
    (Number(close.slice(5, 7)) - Number(due.slice(5, 7)));
  return makeCycle(Number(close.slice(8, 10)), offset);
}

// ------------------------------------------------------------------ previsão do mês

/** Identifica o item na lista "Gastos do mês": a compra parcelada inteira ou a transação. */
function itemKey(t) {
  return purchaseKey(t) || 'id:' + t.id;
}

/** Fração do mês que ainda falta depois de hoje (0 no último dia). */
function remainingMonthFraction(month, today) {
  if (month > monthOf(today)) return 1;
  if (month < monthOf(today)) return 0;
  var days = daysInMonth(month);
  return (days - Number(today.slice(8, 10))) / days;
}

function byDateDesc_(a, b) { return a.dateIso < b.dateIso ? 1 : a.dateIso > b.dateIso ? -1 : 0; }

/** Itens de lista (gastos e "de outra pessoa"), com valor de saída positivo e chave. */
function listItems_(txs) {
  return txs.filter(function (t) { return t.kind === 'expense' || t.kind === 'thirdparty'; })
    .map(function (t) {
      var o = Object.assign({}, t);
      o.thirdParty = t.kind === 'thirdparty';
      o.value = t.accountType === 'CREDIT' ? t.amount : -t.amount;  // saída positiva
      o.key = itemKey(t);
      return o;
    });
}

/** Ciclo de fechamento de cada cartão: { accountId: cycle }. */
function cardCycles(txs, bills) {
  var ids = {};
  txs.forEach(function (t) { if (t.accountType === 'CREDIT') ids[t.accountId] = true; });
  bills.forEach(function (b) { ids[b.accountId] = true; });
  var cycles = {};
  Object.keys(ids).forEach(function (id) {
    cycles[id] = cycleFromBills(bills.filter(function (b) { return b.accountId === id; }));
  });
  return cycles;
}

/**
 * A fatura (de todos os cartões) que vence em `billMonth`: parcelas, outras compras
 * já lançadas, estimativa do que ainda entra (se aberta), total oficial (se fechada)
 * e os itens, inclusive os de outras pessoas (marcados, fora dos totais).
 */
function billView(txs, bills, billMonth, today, opts) {
  opts = opts || {};
  var avgMonths = opts.avgMonths || 3;
  var card = txs.filter(function (t) { return t.accountType === 'CREDIT' && t.kind === 'expense'; });
  var cycles = cardCycles(txs, bills);
  var ids = Object.keys(cycles);
  var inBill = card.filter(function (t) { return t.billMonth === billMonth; });
  var inst = inBill.filter(function (t) { return t.paymentType === 'INSTALLMENT'; });
  var installmentsTotal = round2(sum(inst, function (t) { return t.spend; }));
  var launched = round2(sum(inBill, function (t) { return t.spend; }));
  var closed = ids.length > 0 && ids.every(function (id) {
    return billMonth < cycles[id].openBillMonth(today);
  });
  var closeDates = ids.map(function (id) { return cycles[id].close(billMonth); }).sort();

  var est = 0;
  var parts = [];
  if (opts.includeCardEstimate !== false) {
    ids.forEach(function (id) {
      var cy = cycles[id];
      var open = cy.openBillMonth(today);
      if (billMonth < open) return;
      var frac = cy.remainingFraction(billMonth, today);
      if (frac <= 0) return;
      var past = [];
      for (var i = 1; i <= avgMonths; i++) past.push(monthAdd(open, -i));
      var avg = sum(card.filter(function (t) {
        return t.accountId === id && t.paymentType !== 'INSTALLMENT' && past.indexOf(t.billMonth) >= 0;
      }), function (t) { return t.spend; }) / avgMonths;
      est += avg * frac;
      parts.push('média de compras à vista das faturas ' + monthLabel(past[past.length - 1]) + '–' +
        monthLabel(past[0]) + ' (' + brl(avg) + ') × ' + Math.round(frac * 100) + '% do ciclo que falta');
    });
  }
  var official = bills.filter(function (b) { return String(b.dueDate).slice(0, 7) === billMonth; });
  var items = listItems_(txs.filter(function (t) {
    return t.accountType === 'CREDIT' && t.billMonth === billMonth;
  })).sort(byDateDesc_);
  var own = items.filter(function (t) { return !t.thirdParty; });
  return {
    billMonth: billMonth, closed: closed, closeDate: closeDates[closeDates.length - 1] || '',
    installmentsTotal: installmentsTotal, installmentsCount: inst.length,
    othersTotal: round2(launched - installmentsTotal), launched: launched,
    estimate: round2(est), estimateDetail: parts.join('; '),
    total: round2(launched + est),
    officialTotal: official.length ? round2(sum(official, function (b) { return b.totalAmount; })) : null,
    items: items, itemsTotal: round2(sum(own, function (t) { return t.value; })), itemsCount: own.length,
    thirdPartyTotal: round2(sum(items.filter(function (t) { return t.thirdParty; }), function (t) { return t.value; })),
  };
}

/**
 * Quanto sai em `target` ("YYYY-MM", mês-calendário de pagamento) — o mês atual ou
 * um mês futuro. Visão de caixa: o que sai da conta no mês.
 *
 * 1. Fatura do cartão que vence no mês: parcelas e demais compras já lançadas nela
 *    (vêm prontas da Pluggy em `billMonth`).
 * 2. Se a fatura ainda não fechou: média das compras à vista das últimas faturas
 *    fechadas × fração do ciclo que ainda falta (por cartão).
 * 3. Mês atual: Pix/débitos já feitos na conta.
 * 4. Estimativa do que ainda vai sair na conta: média mensal dos gastos da conta
 *    nos últimos meses × fração do mês que falta.
 *
 * `items` lista tudo o que já está lançado (1 e 3), inclusive o que é de outra
 * pessoa (marcado, fora do total), para a lista "Gastos do mês".
 */
function forecastMonth(txs, bills, target, today, salary, opts) {
  opts = opts || {};
  var includeCardEstimate = opts.includeCardEstimate !== false;
  var includeBankOther = opts.includeBankOther !== false;
  var avgMonths = opts.avgMonths || 3;
  var cur = monthOf(today);

  var lines = [];

  // 1–2. fatura do cartão que vence no mês (+ estimativa, se aberta)
  var bv = billView(txs, bills, target, today, { includeCardEstimate: includeCardEstimate, avgMonths: avgMonths });
  var billNote = 'fatura que vence em ' + monthLabel(target) + (bv.closed ? ' (fechada)' : '');
  lines.push({ label: 'Fatura do cartão — parcelas', amount: bv.installmentsTotal,
    detail: bv.installmentsCount + ' parcelas; ' + billNote, estimate: false });
  lines.push({ label: 'Fatura do cartão — outras compras já lançadas', amount: bv.othersTotal,
    detail: 'compras à vista, estornos e encargos já na ' + billNote, estimate: false });
  if (bv.estimateDetail) {
    lines.push({ label: 'Fatura do cartão — compras que ainda vão entrar', amount: bv.estimate,
      detail: bv.estimateDetail, estimate: true });
  }
  var installmentsTotal = bv.installmentsTotal;

  // 3. gastos na conta já feitos no mês (mês atual)
  var bankDone = txs.filter(function (t) {
    return t.accountType !== 'CREDIT' && t.kind === 'expense' && t.month === target && t.localDate <= today;
  });
  if (target <= cur) {
    lines.push({ label: 'Gastos na conta já feitos', amount: round2(sum(bankDone, function (t) { return t.spend; })),
      detail: bankDone.length + ' Pix/débitos em ' + monthLabel(target) + ' até hoje', estimate: false });
  }

  // 4. estimativa do que ainda vai sair na conta
  if (includeBankOther) {
    var pastM = [];
    for (var j = 1; j <= avgMonths; j++) pastM.push(monthAdd(cur, -j));
    var avgBank = sum(txs.filter(function (t) {
      return t.accountType !== 'CREDIT' && t.kind === 'expense' && pastM.indexOf(t.month) >= 0;
    }), function (t) { return t.spend; }) / avgMonths;
    var fracM = remainingMonthFraction(target, today);
    if (avgBank && fracM > 0) {
      lines.push({
        label: target === cur ? 'Gastos na conta — estimativa até o fim do mês' : 'Gastos na conta — estimativa',
        amount: round2(avgBank * fracM),
        detail: 'média mensal de ' + monthLabel(pastM[pastM.length - 1]) + ' a ' + monthLabel(pastM[0]) +
          ' (' + brl(avgBank) + ')' + (fracM < 1 ? ' × ' + Math.round(fracM * 100) + '% do mês que falta' : ''),
        estimate: true,
      });
    }
  }

  // itens já lançados no mês (inclui os de outras pessoas, marcados)
  var items = bv.items.concat(listItems_(txs.filter(function (t) {
    return t.accountType !== 'CREDIT' && t.month === target && t.localDate <= today;
  }))).sort(byDateDesc_);
  var own = items.filter(function (t) { return !t.thirdParty; });
  var thirdPartyTotal = round2(sum(items.filter(function (t) { return t.thirdParty; }),
    function (t) { return t.value; }));
  if (thirdPartyTotal) {
    lines[0].detail += '; sem os itens de outras pessoas (' + brl(thirdPartyTotal) + ')';
  }

  var total = round2(sum(lines, function (l) { return l.amount; }));
  salary = Number(salary) || 0;
  return {
    month: target, isCurrentMonth: target === cur, salary: salary, lines: lines, total: total,
    remaining: round2(salary - total), installmentsTotal: installmentsTotal, items: items,
    itemsTotal: round2(sum(own, function (t) { return t.value; })), itemsCount: own.length,
    thirdPartyTotal: thirdPartyTotal,
  };
}

/** Soma das transações por fatura × total oficial da fatura. */
function billCheck(txs, bills) {
  var sums = {};
  txs.forEach(function (t) {
    // valor bruto: compras de outras pessoas também estão na fatura oficial
    if (t.accountType === 'CREDIT' && t.kind !== 'internal' && t.billMonth) {
      var k = t.accountId + '|' + t.billMonth;
      sums[k] = (sums[k] || 0) + t.amount;
    }
  });
  return bills.map(function (b) {
    var bm = b.dueDate.slice(0, 7);
    var s = round2(sums[b.accountId + '|' + bm] || 0);
    return { billMonth: bm, accountId: b.accountId, total: round2(b.totalAmount), transactions: s,
      difference: round2(b.totalAmount - s) };
  }).sort(function (a, b) { return a.billMonth < b.billMonth ? 1 : -1; });
}

// ------------------------------------------------------------------ métricas

/** Gastos efetivos (data da compra/parcela <= hoje), sem movimentações internas. */
function spentUntil(txs, today) {
  return txs.filter(function (t) { return t.kind === 'expense' && t.localDate <= today; });
}

function byCategory(txs, month, today) {
  var prevMonth = monthAdd(month, -1);
  var cur = {};
  var prev = {};
  spentUntil(txs, today).forEach(function (t) {
    if (t.month === month) cur[t.categoryPt] = (cur[t.categoryPt] || 0) + t.spend;
    else if (t.month === prevMonth) prev[t.categoryPt] = (prev[t.categoryPt] || 0) + t.spend;
  });
  var cats = {};
  Object.keys(cur).concat(Object.keys(prev)).forEach(function (c) { cats[c] = true; });
  return Object.keys(cats).map(function (c) {
    var a = cur[c] || 0;
    var p = prev[c] || 0;
    return { category: c, current: round2(a), previous: round2(p), change: round2(a - p) };
  }).filter(function (r) {
    return Math.abs(r.current) > 0.005 || Math.abs(r.previous) > 0.005;
  }).sort(function (a, b) { return b.current - a.current; });
}

function topCounterparties(txs, month, today, n) {
  n = n || 10;
  var g = {};
  spentUntil(txs, today).forEach(function (t) {
    if (t.month !== month || t.spend <= 0) return;
    var e = g[t.counterparty] || (g[t.counterparty] = { counterparty: t.counterparty, total: 0, count: 0 });
    e.total += t.spend;
    e.count += 1;
  });
  return Object.keys(g).map(function (k) {
    return { counterparty: g[k].counterparty, total: round2(g[k].total), count: g[k].count };
  }).sort(function (a, b) { return b.total - a.total; }).slice(0, n);
}

function monthlySeries(txs, today, months) {
  months = months || 12;
  var cur = monthOf(today);
  var keep = [];
  for (var i = months - 1; i >= 0; i--) keep.push(monthAdd(cur, -i));
  var spent = {};
  var income = {};
  spentUntil(txs, today).forEach(function (t) { spent[t.month] = (spent[t.month] || 0) + t.spend; });
  txs.forEach(function (t) {
    if (t.kind === 'income') income[t.month] = (income[t.month] || 0) + t.amount;
  });
  return keep.map(function (m) {
    return { month: m, spent: round2(spent[m] || 0), income: round2(income[m] || 0) };
  });
}

/** Meses com alguma transação (mais recente primeiro), até hoje. */
function availableMonths(txs, today) {
  var seen = {};
  txs.forEach(function (t) { if (t.localDate <= today) seen[t.month] = true; });
  return Object.keys(seen).sort().reverse();
}

if (typeof module !== 'undefined' && module.exports) {
  module.exports = {
    INTERNAL_USER_CATEGORY: INTERNAL_USER_CATEGORY, THIRD_PARTY_USER_CATEGORY: THIRD_PARTY_USER_CATEGORY,
    userCategoryOptions: userCategoryOptions, baseDescription: baseDescription, purchaseKey: purchaseKey,
    categoryPt: categoryPt, round2: round2, brl: brl, localDateOf: localDateOf,
    todayLocal: todayLocal, monthAdd: monthAdd, monthLabel: monthLabel,
    parseMonthLabel: parseMonthLabel, parseItemIds: parseItemIds, invalidItemIds: invalidItemIds,
    counterpartyOf: counterpartyOf, normalizePluggyTx: normalizePluggyTx, normalizeBill: normalizeBill,
    bankLabel: bankLabel, itemWarnings: itemWarnings, accountWarnings: accountWarnings,
    normalizeAccount: normalizeAccount, mergeTransactions: mergeTransactions, mergeBills: mergeBills,
    isCardBillPayment: isCardBillPayment, classifyTx: classifyTx, classifyAll: classifyAll, makeCycle: makeCycle,
    cycleFromBills: cycleFromBills, cardCycles: cardCycles, billView: billView, itemKey: itemKey, remainingMonthFraction: remainingMonthFraction,
    forecastMonth: forecastMonth,
    billCheck: billCheck, byCategory: byCategory, topCounterparties: topCounterparties,
    monthlySeries: monthlySeries, availableMonths: availableMonths,
  };
}
