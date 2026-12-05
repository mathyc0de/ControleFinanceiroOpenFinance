// Testes da lógica pura (sheets/src/Analytics.js) com dados sintéticos.
// Os casos espelham tests/test_analytics.py (v1 em Python) para garantir o porte.
const test = require('node:test');
const assert = require('node:assert/strict');
const A = require('../src/Analytics.js');

const TODAY = '2026-11-20';
const approx = (a, b, tol = 0.01) => assert.ok(Math.abs(a - b) <= tol, `${a} ≉ ${b}`);

function tx(id, accountType, dateIso, amount, o = {}) {
  return {
    id, accountId: o.accountId || (accountType === 'CREDIT' ? 'card' : 'bank'), accountType,
    dateIso, description: o.desc || 'Compra', amount, status: o.status || 'POSTED',
    pluggyCategory: o.category === undefined ? 'Groceries' : o.category,
    userCategory: o.userCategory || '', paymentType: o.paymentType || '',
    billMonth: o.billMonth || '', installmentNumber: o.inst || '', totalInstallments: o.total || '',
    purchaseDate: o.pd || '', counterparty: o.counterparty || o.desc || 'Compra',
  };
}

// cartão fecha dia 1 e vence dia 8 do mesmo mês
const bills = [8, 9, 10, 11].map((m) => ({
  id: `b${m}`, accountId: 'card', dueDate: `2026-${String(m).padStart(2, '0')}-08`,
  closingDate: `2026-${String(m).padStart(2, '0')}-01`, totalAmount: 1000, minimumPayment: 0,
}));

function fixture() {
  const rows = [];
  ['09', '10', '11'].forEach((m, i) => {
    rows.push(tx(`s${i}`, 'CREDIT', `2026-${String(Number(m) - 1).padStart(2, '0')}-15T12:00:00Z`, 900,
      { paymentType: 'SINGLE', billMonth: `2026-${m}` }));
  });
  rows.push(
    tx('d1', 'CREDIT', '2026-11-10T12:00:00Z', 300, { paymentType: 'SINGLE', billMonth: '2026-12' }),
    tx('d2', 'CREDIT', '2026-12-13T03:00:00Z', 100, { desc: 'TV 2/10', category: 'Electronics',
      paymentType: 'INSTALLMENT', billMonth: '2026-12', inst: 2, total: 10, status: 'PENDING',
      pd: '2026-10-13T20:00:00Z' }),
    tx('d3', 'CREDIT', '2026-11-12T12:00:00Z', -50, { desc: 'Estorno de compra', category: 'Shopping',
      paymentType: 'SINGLE', billMonth: '2026-12' }),
    tx('d4', 'CREDIT', '2026-11-08T12:00:00Z', -1000, { desc: 'Pagamento recebido',
      category: 'Credit card payment', paymentType: 'SINGLE', billMonth: '2026-12' }),
    tx('j1', 'CREDIT', '2027-01-13T03:00:00Z', 100, { desc: 'TV 3/10', category: 'Electronics',
      paymentType: 'INSTALLMENT', billMonth: '2027-01', inst: 3, total: 10, status: 'PENDING',
      pd: '2026-10-13T20:00:00Z' }),
  );
  ['08', '09', '10', '11'].forEach((m, i) => {
    rows.push(tx(`r${i}`, 'BANK', `2026-${m}-05T12:00:00Z`, -1500, {
      desc: 'Transferência enviada pelo Pix|Imobiliaria', category: 'Transfers', counterparty: 'Imobiliaria' }));
    rows.push(tx(`f${i}`, 'BANK', `2026-${m}-08T12:00:00Z`, -1000, { desc: 'Pagamento de fatura',
      category: 'Transfers' }));
    rows.push(tx(`i${i}`, 'BANK', `2026-${m}-02T12:00:00Z`, 5000, {
      desc: 'Transferência Recebida|Empresa', category: 'Salary' }));
  });
  rows.push(tx('p1', 'BANK', '2026-10-20T12:00:00Z', -200, {
    desc: 'Transferência enviada pelo Pix|Eu Mesmo', category: 'Same person transfer' }));
  rows.push(tx('o1', 'BANK', '2026-10-21T12:00:00Z', -90, {
    desc: 'Compra no débito|Padaria', category: 'Eating out', counterparty: 'Padaria' }));
  return A.classifyAll(rows);
}

const byId = (txs) => Object.fromEntries(txs.map((t) => [t.id, t]));

test('classifica sinais e movimentações internas', () => {
  const t = byId(fixture());
  assert.equal(t.d1.spend, 300); assert.equal(t.d1.kind, 'expense');
  assert.equal(t.d3.spend, -50); // estorno reduz o gasto
  assert.equal(t.d4.kind, 'internal'); assert.equal(t.d4.spend, 0);
  assert.equal(t.f0.kind, 'internal'); // pagamento de fatura na conta
  assert.equal(t.p1.kind, 'internal'); // pix para si mesmo
  assert.equal(t.r0.spend, 1500); assert.equal(t.r0.kind, 'expense');
  assert.equal(t.i0.kind, 'income');
  assert.equal(t.d1.categoryPt, 'Supermercado');
});

test('mês local usa o fuso de Brasília', () => {
  const [t] = A.classifyAll([tx('x', 'BANK', '2026-12-01T02:00:00Z', -10)]);
  assert.equal(t.month, '2026-11'); // 23h do dia 30/11 em Brasília
  assert.equal(A.todayLocal(new Date('2026-12-01T02:00:00Z')), '2026-11-30');
});

test('pagamento da fatura no cartão com categoria errada não vira estorno', () => {
  const card = (amount, desc, o = {}) => A.classifyAll([
    tx('x', 'CREDIT', '2026-11-09T12:00:00Z', amount, { desc, category: 'Shopping', billMonth: '2026-12', ...o }),
  ])[0];
  for (const desc of ['PAGAMENTO ON LINE', 'pagamento on line', 'Pagamento PIX', 'PAGAMENTO COM SALDO']) {
    assert.equal(card(-300, desc).kind, 'internal', desc);
    assert.equal(card(-300, desc).spend, 0);
  }
  assert.equal(card(-80, 'Loja Exemplo').spend, -80); // estorno de verdade continua
  assert.equal(card(120, 'Pagamento Loja').kind, 'expense'); // compra, não crédito
  assert.equal(card(-300, 'PAGAMENTO ON LINE', { userCategory: 'Lazer' }).kind, 'expense'); // usuário vence
  const [boleto] = A.classifyAll([
    tx('b', 'BANK', '2026-11-09T12:00:00Z', -90, { desc: 'Pagamento de boleto', category: 'Services' }),
  ]);
  assert.equal(boleto.kind, 'expense'); // na conta corrente continua sendo gasto
});

test('"Minha categoria" vence a classificação automática', () => {
  const [a, b, c] = A.classifyAll([
    tx('a', 'BANK', '2026-11-05T12:00:00Z', -300, { category: 'Transfers',
      userCategory: A.INTERNAL_USER_CATEGORY }),
    tx('b', 'BANK', '2026-11-05T12:00:00Z', -300, { category: 'Same person transfer', userCategory: 'Aluguel' }),
    tx('c', 'CREDIT', '2026-11-05T12:00:00Z', 50, { userCategory: 'Lazer' }),
  ]);
  assert.equal(a.kind, 'internal');
  assert.equal(b.kind, 'expense'); assert.equal(b.categoryPt, 'Aluguel');
  assert.equal(c.categoryPt, 'Lazer');
});

test('ciclo do cartão', () => {
  const cy = A.cycleFromBills(bills);
  assert.deepEqual([cy.closingDay, cy.closingOffset], [1, 0]);
  assert.equal(cy.openBillMonth(TODAY), '2026-12');
  assert.equal(cy.openBillMonth('2026-12-01'), '2027-01'); // fecha no próprio dia 1
  approx(cy.remainingFraction('2026-12', TODAY), 11 / 30, 1e-9);
  assert.equal(cy.remainingFraction('2027-01', TODAY), 1);
  assert.equal(cy.remainingFraction('2026-11', TODAY), 0);
});

test('ciclo com fechamento no mês anterior ao vencimento', () => {
  const cy = A.cycleFromBills([{ id: 'x', accountId: 'c', dueDate: '2026-11-05', closingDate: '2026-10-27' }]);
  assert.deepEqual([cy.closingDay, cy.closingOffset], [27, -1]);
  assert.equal(cy.close('2026-12'), '2026-11-27');
  assert.equal(cy.openBillMonth('2026-11-20'), '2026-12');
  assert.equal(cy.openBillMonth('2026-11-28'), '2027-01');
});

test('previsão do próximo mês', () => {
  const fc = A.forecastMonth(fixture(), bills, '2026-12', TODAY, 5000);
  const lines = Object.fromEntries(fc.lines.map((l) => [l.label, l.amount]));
  assert.equal(lines['Fatura do cartão — parcelas'], 100);
  assert.equal(lines['Fatura do cartão — outras compras já lançadas'], 250); // 300 − 50 (estorno)
  approx(lines['Fatura do cartão — compras que ainda vão entrar'], 900 * 11 / 30);
  // média mensal da conta em ago–out: aluguel 1500 ×3 + padaria 90
  approx(lines['Gastos na conta — estimativa'], (1500 * 3 + 90) / 3);
  assert.ok(!('Gastos na conta já feitos' in lines)); // mês futuro
  approx(fc.total, 100 + 250 + 330 + 1530);
  approx(fc.remaining, 5000 - fc.total);
  assert.equal(fc.isCurrentMonth, false);
  assert.deepEqual(fc.items.map((t) => t.id).sort(), ['d1', 'd2', 'd3']);
  assert.equal(fc.itemsTotal, 350);
});

test('mês atual: fatura que vence no mês + conta já gasta + estimativa do resto do mês', () => {
  const fc = A.forecastMonth(fixture(), bills, '2026-11', TODAY, 5000);
  const lines = Object.fromEntries(fc.lines.map((l) => [l.label, l.amount]));
  assert.equal(fc.isCurrentMonth, true);
  assert.equal(lines['Fatura do cartão — parcelas'], 0);
  assert.equal(lines['Fatura do cartão — outras compras já lançadas'], 900);
  assert.ok(!('Fatura do cartão — compras que ainda vão entrar' in lines)); // fatura de nov já fechou
  assert.equal(lines['Gastos na conta já feitos'], 1500); // aluguel de 05/11 (fatura paga é interna)
  approx(lines['Gastos na conta — estimativa até o fim do mês'], 1530 * 10 / 30);
  approx(fc.total, 900 + 1500 + 510);
  approx(fc.remaining, 5000 - 2910);
  // lista: tudo que já está lançado no mês, mais recente primeiro
  assert.deepEqual(fc.items.map((t) => [t.id, t.value]), [['r3', 1500], ['s2', 900]]);
  assert.equal(fc.itemsTotal, 2400);
  assert.equal(fc.itemsCount, 2);
  assert.equal(fc.items[0].key, 'id:r3');
});

test('previsão respeita as opções', () => {
  const fc = A.forecastMonth(fixture(), bills, '2027-01', TODAY, 5000, {
    includeCardEstimate: false, includeBankOther: false });
  assert.deepEqual(fc.lines.map((l) => l.label),
    ['Fatura do cartão — parcelas', 'Fatura do cartão — outras compras já lançadas']);
  assert.equal(fc.total, 100);
});

test('fração do mês que falta', () => {
  approx(A.remainingMonthFraction('2026-11', TODAY), 10 / 30, 1e-9);
  assert.equal(A.remainingMonthFraction('2026-12', TODAY), 1);
  assert.equal(A.remainingMonthFraction('2026-10', TODAY), 0);
  assert.equal(A.remainingMonthFraction('2026-11', '2026-11-30'), 0);
});

test('fatura fechada não tem estimativa', () => {
  const fc = A.forecastMonth(fixture(), bills, '2026-12', '2026-12-03', 0);
  assert.ok(!fc.lines.some((l) => l.label.includes('ainda vão entrar')));
  assert.match(fc.lines[0].detail, /fechada/);
});

test('estimativa soma os ciclos de cada cartão', () => {
  const txs = fixture().concat(A.classifyAll([
    tx('k1', 'CREDIT', '2026-10-20T12:00:00Z', 600, { accountId: 'card2', paymentType: 'SINGLE',
      billMonth: '2026-11' }),
  ]));
  const bills2 = bills.concat([{ id: 'c2', accountId: 'card2', dueDate: '2026-11-15',
    closingDate: '2026-11-05', totalAmount: 600 }]);
  // card2 fecha dia 5: fatura de dez está aberta, falta (5/12 − 20/11) = 15 de 30 dias
  const fc = A.forecastMonth(txs, bills2, '2026-12', TODAY, 0, { includeBankOther: false });
  const est = fc.lines.find((l) => l.label.includes('ainda vão entrar'));
  approx(est.amount, 900 * 11 / 30 + (600 / 3) * 15 / 30);
});

test('chave da compra parcelada agrupa as parcelas', () => {
  const t = byId(fixture());
  assert.ok(A.purchaseKey(t.d2));
  assert.equal(A.purchaseKey(t.d2), A.purchaseKey(t.j1)); // 2/10 e 3/10 da mesma compra
  assert.equal(A.purchaseKey(t.d1), ''); // compra à vista não tem chave
  const other = { ...t.d2, totalInstallments: 12 };
  assert.notEqual(A.purchaseKey(other), A.purchaseKey(t.d2));
  // centavos diferentes na 1ª parcela não separam a compra
  assert.equal(A.purchaseKey({ ...t.d2, amount: 100.07 }), A.purchaseKey(t.d2));
  // sem data da compra: usa descrição + nº de parcelas + valor
  const noPd = { ...t.d2, purchaseDate: '' };
  assert.equal(A.purchaseKey(noPd), A.purchaseKey({ ...t.j1, purchaseDate: '' }));
  assert.equal(A.baseDescription('Loja X 12/12'), 'Loja X');
});

test('compra de outra pessoa sai da previsão e dos gastos, mas fica na conferência', () => {
  const rows = fixture().map((t) => (t.id === 'd2' || t.id === 'j1'
    ? { ...t, userCategory: A.THIRD_PARTY_USER_CATEGORY } : t));
  const txs = A.classifyAll(rows);
  const t = byId(txs);
  assert.equal(t.d2.kind, 'thirdparty');
  assert.equal(t.d2.spend, 0);
  const fc = A.forecastMonth(txs, bills, '2026-12', TODAY, 5000);
  const lines = Object.fromEntries(fc.lines.map((l) => [l.label, l.amount]));
  assert.equal(lines['Fatura do cartão — parcelas'], 0);
  assert.equal(fc.thirdPartyTotal, 100);
  const d2 = fc.items.find((i) => i.id === 'd2'); // continua listada (para poder desmarcar)
  assert.equal(d2.thirdParty, true);
  assert.equal(fc.itemsTotal, 250);
  assert.equal(A.forecastMonth(txs, bills, '2027-01', TODAY, 0).installmentsTotal, 0); // vale p/ todas
  const dec = A.billCheck(txs, bills.concat([{ id: 'b12', accountId: 'card', dueDate: '2026-12-08',
    closingDate: '2026-12-01', totalAmount: 350 }])).find((r) => r.billMonth === '2026-12');
  assert.equal(dec.transactions, 350); // 300 + 100 − 50: a fatura oficial inclui a parcela
  assert.ok(A.userCategoryOptions().includes(A.THIRD_PARTY_USER_CATEGORY));
});

test('Pix ou compra à vista de outra pessoa: marca só aquele item', () => {
  const t = byId(fixture());
  assert.equal(A.itemKey(t.d2), A.purchaseKey(t.d2)); // parcela: a compra inteira
  assert.equal(A.itemKey(t.d1), 'id:d1');
  const txs = A.classifyAll(fixture().map((x) => (x.id === 'r3' ? { ...x, userCategory: A.THIRD_PARTY_USER_CATEGORY } : x)));
  const fc = A.forecastMonth(txs, bills, '2026-11', TODAY, 0);
  const lines = Object.fromEntries(fc.lines.map((l) => [l.label, l.amount]));
  assert.equal(lines['Gastos na conta já feitos'], 0);
  assert.equal(fc.thirdPartyTotal, 1500);
  assert.equal(fc.items.find((i) => i.id === 'r3').thirdParty, true);
});

test('métricas', () => {
  const txs = fixture();
  const cats = Object.fromEntries(A.byCategory(txs, '2026-11', TODAY).map((r) => [r.category, r]));
  assert.equal(cats['Transferências'].current, 1500);
  assert.ok(!('Eletrônicos' in cats)); // parcela futura não conta como gasto ainda
  const series = Object.fromEntries(A.monthlySeries(txs, TODAY, 4).map((r) => [r.month, r]));
  assert.equal(series['2026-10'].spent, 900 + 1500 + 90);
  assert.equal(series['2026-10'].income, 5000);
  assert.equal(A.topCounterparties(txs, '2026-10', TODAY)[0].counterparty, 'Imobiliaria');
});

test('conferência das faturas', () => {
  const chk = Object.fromEntries(A.billCheck(fixture(), bills).map((r) => [r.billMonth, r]));
  assert.equal(chk['2026-09'].transactions, 900);
  assert.equal(chk['2026-09'].difference, 100);
});

test('normaliza transação da Pluggy e o favorecido', () => {
  const raw = {
    id: 't', date: '2026-11-10T12:00:00.000Z', description: 'Transferência enviada pelo Pix|FULANO DE TAL',
    amount: -10, status: 'POSTED', category: 'Transfers', merchant: null,
    creditCardMetadata: null,
  };
  const r = A.normalizePluggyTx(raw, { id: 'acc', type: 'BANK' });
  assert.equal(r.counterparty, 'FULANO DE TAL');
  assert.equal(r.billMonth, '');
  const card = A.normalizePluggyTx({ ...raw, description: 'Academia Exemplo 2/12', merchant: { name: 'Academia Exemplo LTDA' },
    creditCardMetadata: { paymentType: 'INSTALLMENT', billForecastDate: '2027-01', installmentNumber: 2,
      totalInstallments: 12, purchaseDate: '2026-10-13T20:12:20.001Z' } }, { id: 'c', type: 'CREDIT' });
  assert.equal(card.purchaseDate, '2026-10-13T20:12:20.001Z');
  assert.equal(card.counterparty, 'Academia Exemplo LTDA');
  assert.deepEqual([card.billMonth, card.installmentNumber, card.totalInstallments], ['2027-01', 2, 12]);
});

test('compra em moeda estrangeira usa o valor na moeda da conta', () => {
  const raw = {
    id: 'fx', date: '2026-11-08T12:00:00.000Z', description: 'Assinatura Exemplo', amount: 20,
    currencyCode: 'USD', amountInAccountCurrency: 110.5, status: 'POSTED', category: 'Services',
    creditCardMetadata: { paymentType: 'CASH', billForecastDate: '2026-12' },
  };
  assert.equal(A.normalizePluggyTx(raw, { id: 'c', type: 'CREDIT' }).amount, 110.5);
  // sem conversão (compra em reais): continua usando amount
  const brl = { ...raw, currencyCode: 'BRL', amount: 42, amountInAccountCurrency: null };
  assert.equal(A.normalizePluggyTx(brl, { id: 'c', type: 'CREDIT' }).amount, 42);
  const semCampo = { ...brl };
  delete semCampo.amountInAccountCurrency;
  assert.equal(A.normalizePluggyTx(semCampo, { id: 'c', type: 'CREDIT' }).amount, 42);
});

test('avisos de item: status, consentimento, sem contas e dados parados', () => {
  const now = '2026-11-20T15:00:00Z';
  const ok = { status: 'UPDATED', executionStatus: 'SUCCESS', lastUpdatedAt: '2026-11-20T10:00:00Z',
    consentExpiresAt: '2027-11-20T00:00:00Z' };
  assert.deepEqual(A.itemWarnings(ok, 2, now), []);
  assert.match(A.itemWarnings({ ...ok, status: 'OUTDATED', executionStatus: 'ERROR' }, 2, now)[0], /falhou \(ERROR\)/);
  assert.match(A.itemWarnings({ ...ok, status: 'LOGIN_ERROR', error: { message: 'Consentimento revogado' } }, 2, now)[0],
    /LOGIN_ERROR \(Consentimento revogado\)/);
  assert.match(A.itemWarnings({ ...ok, consentExpiresAt: '2026-11-01T00:00:00Z' }, 2, now)[0], /consentimento venceu em 2026-11-01/);
  assert.match(A.itemWarnings(ok, 0, now)[0], /nenhuma conta/);
  assert.match(A.itemWarnings({ ...ok, lastUpdatedAt: '2026-11-10T00:00:00Z' }, 2, now)[0], /desde 2026-11-10/);
  // atualizando agora: não é erro
  assert.deepEqual(A.itemWarnings({ ...ok, status: 'UPDATING' }, 2, now), []);
});

test('cartão com limite usado e nenhuma transação vira aviso', () => {
  assert.match(A.accountWarnings({ type: 'CREDIT', balance: 300 }, 0)[0], /não enviou nenhuma compra/);
  assert.equal(A.accountWarnings({ type: 'CREDIT', balance: 300 }, 5).length, 0);
  assert.equal(A.accountWarnings({ type: 'CREDIT', balance: 0 }, 0).length, 0);
  assert.equal(A.accountWarnings({ type: 'BANK', balance: 300 }, 0).length, 0);
});

test('nome do banco para avisos', () => {
  const id = '12345678-aaaa-bbbb-cccc-dddddddddddd';
  assert.equal(A.bankLabel(id, { connector: { name: 'MeuPluggy' } }, [{ name: 'Banco Exemplo S.A. - IP' }]), 'Banco Exemplo S.A.');
  assert.equal(A.bankLabel(id, {}, [{ type: 'CREDIT', name: 'Platinum' }, { type: 'BANK', name: 'Banco Z - IP' }]), 'Banco Z');
  assert.equal(A.bankLabel(id, { connector: { name: 'MeuPluggy' } }, []), 'Banco 12345678…');
  assert.equal(A.bankLabel(id, { connector: { name: 'Banco Y' } }, []), 'Banco Y');
});

test('mescla preserva "Minha categoria", histórico e remove pendentes que sumiram', () => {
  const existing = [
    { id: 'a', accountId: 'x', status: 'POSTED', dateIso: '2026-11-01', userCategory: 'Lazer', amount: 1 },
    { id: 'old', accountId: 'x', status: 'POSTED', dateIso: '2025-01-01', userCategory: '', amount: 2 },
    { id: 'gone', accountId: 'x', status: 'PENDING', dateIso: '2026-12-01', userCategory: '', amount: 3 },
    { id: 'other', accountId: 'y', status: 'PENDING', dateIso: '2026-12-02', userCategory: '', amount: 4 },
  ];
  const fetched = [{ id: 'a', accountId: 'x', status: 'POSTED', dateIso: '2026-11-01', userCategory: '', amount: 9 }];
  const merged = A.mergeTransactions(existing, fetched, { x: true });
  assert.deepEqual(merged.map((r) => r.id), ['other', 'a', 'old']);
  assert.equal(merged.find((r) => r.id === 'a').userCategory, 'Lazer');
  assert.equal(merged.find((r) => r.id === 'a').amount, 9);
});

test('utilitários', () => {
  assert.equal(A.brl(1234.5), 'R$ 1.234,50');
  assert.equal(A.brl(-0.5), '-R$ 0,50');
  assert.equal(A.monthAdd('2026-12', 1), '2027-01');
  assert.equal(A.monthAdd('2026-01', -1), '2025-12');
  assert.equal(A.monthLabel('2026-12'), 'dez/2026');
  assert.equal(A.parseMonthLabel('dez/2026'), '2026-12');
  assert.equal(A.parseMonthLabel('2027-03'), '2027-03');
  assert.equal(A.parseMonthLabel('xyz'), null);
  const ids = A.parseItemIds('aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee, abc\naaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee');
  assert.deepEqual(ids, ['aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee', 'abc']);
  assert.deepEqual(A.invalidItemIds(ids), ['abc']);
  assert.ok(A.userCategoryOptions().includes(A.INTERNAL_USER_CATEGORY));
});
