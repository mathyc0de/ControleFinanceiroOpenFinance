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

function median(values) {
  var v = values.slice().sort(function (a, b) { return a - b; });
  var n = v.length;
  if (!n) return 0;
  return n % 2 ? v[(n - 1) / 2] : (v[n / 2 - 1] + v[n / 2]) / 2;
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

/** Transação crua da Pluggy -> registro armazenado na aba Transações. */
function normalizePluggyTx(t, account) {
  var cc = t.creditCardMetadata || {};
  return {
    id: t.id,
    accountId: account.id,
    accountType: account.type,
    dateIso: t.date,
    description: t.description || '',
    amount: Number(t.amount),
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

function classifyTx(r) {
  var desc = r.description || '';
  var userCat = String(r.userCategory || '').trim();
  var category = userCat || r.pluggyCategory || '';
  var internal;
  var thirdParty = userCat === THIRD_PARTY_USER_CATEGORY;
  if (userCat) {
    internal = userCat === INTERNAL_USER_CATEGORY;  // a escolha do usuário vence
  } else {
    internal = INTERNAL_CATEGORIES.indexOf(category) >= 0 ||
      INTERNAL_PREFIXES.some(function (p) { return desc.indexOf(p) === 0; });
  }
  var isCard = r.accountType === 'CREDIT';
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

// ------------------------------------------------------------------ recorrentes

/**
 * Saídas da conta corrente que se repetem mês a mês (mesmo favorecido).
 * Recorrente = aparece em >= minMonths meses distintos da janela e em pelo menos
 * um dos 2 meses mais recentes (descarta o que já acabou).
 * Valor esperado = mediana do total mensal com esse favorecido.
 */
function detectRecurring(txs, today, opts) {
  opts = opts || {};
  var windowMonths = opts.windowMonths || 6;
  var minMonths = opts.minMonths || 3;
  var cur = monthOf(today);
  var months = {};
  for (var i = 0; i < windowMonths; i++) months[monthAdd(cur, -i)] = true;
  var prev = monthAdd(cur, -1);
  var exp = txs.filter(function (t) {
    return t.kind === 'expense' && t.accountType !== 'CREDIT' && months[t.month];
  }).sort(function (a, b) { return a.dateIso < b.dateIso ? -1 : a.dateIso > b.dateIso ? 1 : 0; });
  var groups = {};
  exp.forEach(function (t) {
    var key = t.counterparty.toLowerCase();
    var g = groups[key] || (groups[key] = { monthly: {}, last: null });
    g.monthly[t.month] = (g.monthly[t.month] || 0) + t.spend;
    g.last = t;
  });
  var rows = [];
  Object.keys(groups).forEach(function (key) {
    var g = groups[key];
    var ms = Object.keys(g.monthly).sort();
    if (ms.length >= minMonths && (g.monthly[cur] !== undefined || g.monthly[prev] !== undefined)) {
      rows.push({
        counterparty: g.last.counterparty,
        months: ms.length,
        expected: round2(median(ms.map(function (m) { return g.monthly[m]; }))),
        lastMonth: ms[ms.length - 1],
        categoryPt: g.last.categoryPt,
        paidThisMonth: g.monthly[cur] !== undefined,
      });
    }
  });
  return rows.sort(function (a, b) { return b.expected - a.expected; });
}

// ------------------------------------------------------------------ previsão

/**
 * Quanto vai sair em `target` (mês-calendário de pagamento, "YYYY-MM").
 *
 * 1. Fatura do cartão que vence no mês: tudo que já está lançado nela (compras,
 *    parcelas, estornos) — vem pronto da Pluggy em `billMonth`.
 * 2. Se a fatura ainda não fechou: média das compras à vista das últimas faturas
 *    fechadas × fração do ciclo que ainda falta (por cartão).
 * 3. Débitos recorrentes na conta corrente.
 * 4. Outros gastos da conta (média dos últimos meses, sem os recorrentes).
 */
function forecastMonth(txs, bills, target, today, salary, opts) {
  opts = opts || {};
  var includeCardEstimate = opts.includeCardEstimate !== false;
  var includeBankOther = opts.includeBankOther !== false;
  var avgMonths = opts.avgMonths || 3;
  var excluded = {};
  (opts.excludedRecurring || []).forEach(function (s) { excluded[String(s).toLowerCase()] = true; });

  var lines = [];
  var card = txs.filter(function (t) { return t.accountType === 'CREDIT' && t.kind === 'expense'; });

  // ciclos por cartão
  var cardIds = {};
  txs.forEach(function (t) { if (t.accountType === 'CREDIT') cardIds[t.accountId] = true; });
  bills.forEach(function (b) { cardIds[b.accountId] = true; });
  var cycles = {};
  Object.keys(cardIds).forEach(function (id) {
    cycles[id] = cycleFromBills(bills.filter(function (b) { return b.accountId === id; }));
  });
  var ids = Object.keys(cycles);

  // 1. já lançado na fatura: parcelas + demais compras/estornos
  var inBill = card.filter(function (t) { return t.billMonth === target; });
  var instInBill = inBill.filter(function (t) { return t.paymentType === 'INSTALLMENT'; });
  var installmentsTotal = round2(sum(instInBill, function (t) { return t.spend; }));
  // lista inclui as parcelas de outras pessoas (para poder reativá-las)
  var installments = txs.filter(function (t) {
    return t.accountType === 'CREDIT' && t.billMonth === target && t.paymentType === 'INSTALLMENT' &&
      (t.kind === 'expense' || t.kind === 'thirdparty');
  }).map(function (t) {
    var o = Object.assign({}, t);
    o.thirdParty = t.kind === 'thirdparty';
    o.installmentAmount = t.amount;
    return o;
  }).sort(function (a, b) { return b.installmentAmount - a.installmentAmount; });
  var thirdPartyTotal = round2(sum(installments.filter(function (t) { return t.thirdParty; }),
    function (t) { return t.installmentAmount; }));
  var allClosed = ids.length > 0 && ids.every(function (id) {
    return target < cycles[id].openBillMonth(today);
  });
  var billNote = 'fatura que vence em ' + monthLabel(target) + (allClosed ? ' (fechada)' : '');
  lines.push({
    label: 'Fatura do cartão — parcelas',
    amount: installmentsTotal,
    detail: instInBill.length + ' parcelas; ' + billNote +
      (thirdPartyTotal ? '; sem ' + brl(thirdPartyTotal) + ' de outras pessoas' : ''),
    estimate: false,
  });
  lines.push({
    label: 'Fatura do cartão — outras compras já lançadas',
    amount: round2(sum(inBill, function (t) { return t.spend; }) - installmentsTotal),
    detail: 'compras à vista, estornos e encargos já na ' + billNote,
    estimate: false,
  });

  // 2. estimativa do que ainda vai entrar na fatura aberta
  if (includeCardEstimate) {
    var est = 0;
    var parts = [];
    ids.forEach(function (id) {
      var cy = cycles[id];
      var open = cy.openBillMonth(today);
      if (target < open) return;
      var frac = cy.remainingFraction(target, today);
      if (frac <= 0) return;
      var past = [];
      for (var i = 1; i <= avgMonths; i++) past.push(monthAdd(open, -i));
      var singleSum = sum(card.filter(function (t) {
        return t.accountId === id && t.paymentType !== 'INSTALLMENT' && past.indexOf(t.billMonth) >= 0;
      }), function (t) { return t.spend; });
      var avg = singleSum / avgMonths;
      est += avg * frac;
      parts.push('média de compras à vista das faturas ' + monthLabel(past[past.length - 1]) + '–' +
        monthLabel(past[0]) + ' (' + brl(avg) + ') × ' + Math.round(frac * 100) + '% do ciclo que falta');
    });
    if (parts.length) {
      lines.push({ label: 'Fatura do cartão — compras que ainda vão entrar', amount: round2(est),
        detail: parts.join('; '), estimate: true });
    }
  }

  // 3. recorrentes da conta
  var rec = detectRecurring(txs, today).filter(function (r) {
    return !excluded[r.counterparty.toLowerCase()];
  });
  var recTotal = sum(rec, function (r) { return r.expected; });
  if (recTotal) {
    lines.push({ label: 'Débitos recorrentes na conta', amount: round2(recTotal),
      detail: rec.length + ' favorecidos que se repetem todo mês (valor mediano)', estimate: true });
  }

  // 4. demais gastos da conta
  if (includeBankOther) {
    var cur = monthOf(today);
    var pastM = [];
    for (var j = 1; j <= avgMonths; j++) pastM.push(monthAdd(cur, -j));
    var recKeys = Object.assign({}, excluded);
    rec.forEach(function (r) { recKeys[r.counterparty.toLowerCase()] = true; });
    var other = sum(txs.filter(function (t) {
      return t.accountType !== 'CREDIT' && t.kind === 'expense' && pastM.indexOf(t.month) >= 0 &&
        !recKeys[t.counterparty.toLowerCase()];
    }), function (t) { return t.spend; }) / avgMonths;
    if (other) {
      lines.push({ label: 'Outros gastos na conta (Pix, débito)', amount: round2(other),
        detail: 'média de ' + monthLabel(pastM[pastM.length - 1]) + ' a ' + monthLabel(pastM[0]) +
          ', sem os recorrentes', estimate: true });
    }
  }

  var total = round2(sum(lines, function (l) { return l.amount; }));
  salary = Number(salary) || 0;
  return {
    month: target, salary: salary, lines: lines, total: total,
    remaining: round2(salary - total), installments: installments, recurring: rec,
    installmentsTotal: installmentsTotal, thirdPartyTotal: thirdPartyTotal,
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
    categoryPt: categoryPt, round2: round2, median: median, brl: brl, localDateOf: localDateOf,
    todayLocal: todayLocal, monthAdd: monthAdd, monthLabel: monthLabel,
    parseMonthLabel: parseMonthLabel, parseItemIds: parseItemIds, invalidItemIds: invalidItemIds,
    counterpartyOf: counterpartyOf, normalizePluggyTx: normalizePluggyTx, normalizeBill: normalizeBill,
    normalizeAccount: normalizeAccount, mergeTransactions: mergeTransactions, mergeBills: mergeBills,
    classifyTx: classifyTx, classifyAll: classifyAll, makeCycle: makeCycle,
    cycleFromBills: cycleFromBills, detectRecurring: detectRecurring, forecastMonth: forecastMonth,
    billCheck: billCheck, byCategory: byCategory, topCounterparties: topCounterparties,
    monthlySeries: monthlySeries, availableMonths: availableMonths,
  };
}
