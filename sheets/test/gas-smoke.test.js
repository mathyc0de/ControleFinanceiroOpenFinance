// Fluxo completo do Apps Script contra o simulador (gas-mock.js) e uma Pluggy falsa:
// abrir planilha nova → configurar → sincronizar → editar → re-sincronizar.
const test = require('node:test');
const assert = require('node:assert/strict');
const { loadProject, userEdit } = require('./gas-mock.js');

const ITEM = '11111111-2222-3333-4444-555555555555';
const SECRET = 'segredo-de-teste-123';

function raw(id, date, amount, o = {}) {
  return {
    id, date, description: o.desc || 'Compra', amount, status: o.status || 'POSTED',
    category: o.category || 'Groceries', merchant: null,
    creditCardMetadata: o.bill ? { paymentType: o.pt || 'SINGLE', billForecastDate: o.bill,
      installmentNumber: o.inst, totalInstallments: o.total, purchaseDate: o.pd } : null,
  };
}

function dataset() {
  const card = [];
  ['09', '10', '11'].forEach((m, i) => card.push(raw(`s${i}`, `2026-${String(Number(m) - 1).padStart(2, '0')}-15T12:00:00Z`, 900, { bill: `2026-${m}` })));
  card.push(
    raw('d1', '2026-11-10T12:00:00Z', 300, { bill: '2026-12' }),
    raw('d2', '2026-12-13T03:00:00Z', 100, { desc: 'TV 2/10', category: 'Electronics', bill: '2026-12',
      pt: 'INSTALLMENT', inst: 2, total: 10, status: 'PENDING', pd: '2026-10-13T20:00:00Z' }),
    raw('j1', '2027-01-13T03:00:00Z', 100, { desc: 'TV 3/10', category: 'Electronics', bill: '2027-01',
      pt: 'INSTALLMENT', inst: 3, total: 10, status: 'PENDING', pd: '2026-10-13T20:00:00Z' }),
    raw('m1', '2026-12-20T03:00:00Z', 60, { desc: 'Sofá 1/3', category: 'Houseware', bill: '2026-12',
      pt: 'INSTALLMENT', inst: 1, total: 3, status: 'PENDING', pd: '2026-11-18T20:00:00Z' }),
    raw('d3', '2026-11-08T12:00:00Z', -1000, { desc: 'Pagamento recebido', category: 'Credit card payment', bill: '2026-12' }),
    raw('pend', '2026-11-19T12:00:00Z', 45, { desc: 'Compra pendente', bill: '2026-12', status: 'PENDING' }),
  );
  const bank = [];
  ['08', '09', '10', '11'].forEach((m, i) => {
    bank.push(raw(`r${i}`, `2026-${m}-05T12:00:00Z`, -1500, { desc: 'Transferência enviada pelo Pix|Imobiliaria', category: 'Transfers' }));
    bank.push(raw(`f${i}`, `2026-${m}-08T12:00:00Z`, -1000, { desc: 'Pagamento de fatura', category: 'Transfers' }));
    bank.push(raw(`i${i}`, `2026-${m}-02T12:00:00Z`, 5000, { desc: 'Transferência Recebida|Empresa', category: 'Salary' }));
  });
  bank.push(raw('o1', '2026-10-21T12:00:00Z', -90, { desc: 'Compra no débito|Padaria', category: 'Eating out' }));
  return {
    clientId: 'cid', clientSecret: SECRET,
    items: { [ITEM]: { id: ITEM, status: 'UPDATED', lastUpdatedAt: '2026-11-20T10:00:00Z', connector: { name: 'MeuPluggy' } } },
    accounts: { [ITEM]: [
      { id: 'card', type: 'CREDIT', subtype: 'CREDIT_CARD', name: 'Platinum', balance: 1, creditData: {} },
      { id: 'bank', type: 'BANK', subtype: 'CHECKING_ACCOUNT', name: 'Banco X - Instituição de Pagamento', balance: 2 },
    ] },
    txs: { card, bank },
    bills: { card: [8, 9, 10, 11].map((m) => ({ id: `b${m}`, dueDate: `2026-${String(m).padStart(2, '0')}-08T00:00:00Z`,
      billClosingDate: `2026-${String(m).padStart(2, '0')}-01T00:00:00Z`, totalAmount: 1000 })) },
  };
}

const NOW = '2026-11-20T15:00:00Z';
const form = (o = {}) => ({ clientId: 'cid', clientSecret: SECRET, itemIds: ITEM, autoSync: true, ...o });

function setup() {
  const env = loadProject({ dataset: dataset(), now: NOW, pageSize: 3 });
  env.ctx.onOpen();
  lastEnv = env;
  return env;
}

const sheet = (env, n) => env.ss.getSheetByName(n);
const noErrors = (env) => assert.deepEqual(env.ss.toasts.filter((t) => /^Erro/.test(t)), []);
test.afterEach(() => { if (lastEnv) noErrors(lastEnv); lastEnv = null; });
let lastEnv = null;
const txRows = (env) => {
  const sh = sheet(env, 'Transações');
  return sh.getRange(2, 1, sh.getLastRow() - 1, 20).getValues();
};

test('planilha nova se monta sozinha no onOpen', () => {
  const env = setup();
  const names = env.ss.getSheets().map((s) => s.name);
  assert.deepEqual(names, ['Como começar', 'Previsão', 'Resumo', 'Transações', 'Recorrentes', '_contas', '_faturas', '_sync']);
  assert.ok(['_contas', '_faturas', '_sync'].every((n) => sheet(env, n).hidden));
  assert.equal(env.ss.getRangeByName('PREV_MES').getValue(), 'dez/2026');
  assert.match(String(sheet(env, 'Previsão').getRange('A10').getValue()), /Configurar credenciais/);
  // links do guia são texto com link (fórmula dependeria da localidade)
  const start = sheet(env, 'Como começar');
  assert.ok([...start.data.values()].every((v) => !String(v).startsWith('=')));
  assert.ok([...start.links.values()].includes('https://dashboard.pluggy.ai'));
  assert.equal(env.ss.getRangeByName('PREV_SOBRA').getValue(), 'informe o salário');
  // abrir de novo não recria nada
  env.ctx.onOpen();
  assert.equal(env.ss.getSheets().length, 8);
});

test('sobra = salário − previsão e reage ao salário', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  assert.equal(env.ss.getRangeByName('PREV_SOBRA').getValue(), 'informe o salário');
  userEdit(env, 'Previsão', 'B5', 5000);
  const total = env.ss.getRangeByName('PREV_TOTAL').getValue();
  assert.equal(env.ss.getRangeByName('PREV_SOBRA').getValue(), Math.round((5000 - total) * 100) / 100);
});

test('planilha montada pela versão antiga é consertada ao abrir', () => {
  const env = setup();
  // simula o layout antigo: fórmulas com vírgula (#ERROR! em pt_BR) e sem o nome PREV_SOBRA
  delete env.ss.named.PREV_SOBRA;
  sheet(env, 'Previsão').set(4, 5, '=IF(N(B5)>0, N(B5)-N(E5), "informe o salário")');
  sheet(env, 'Como começar').set(5, 1, '=HYPERLINK("https://meu.pluggy.ai","Abra meu.pluggy.ai")');
  sheet(env, 'Transações').set(1, 21, '');           // sem a coluna purchaseDate
  sheet(env, 'Previsão').set(19, 7, '');              // sem a coluna de chave das parcelas
  env.ctx.onOpen();
  assert.equal(sheet(env, 'Transações').get(1, 21), 'purchaseDate');
  assert.equal(sheet(env, 'Previsão').get(19, 6), 'É de outra pessoa?');
  assert.equal(sheet(env, 'Como começar').get(5, 1), 'Abra meu.pluggy.ai');
  assert.equal(sheet(env, 'Como começar').links.get('5:1'), 'https://meu.pluggy.ai');
  env.ctx.salvarConfiguracao(form());
  assert.equal(env.ss.getRangeByName('PREV_SOBRA').getValue(), 'informe o salário');
  // onEdit direto (sem passar pelo onOpen) também funciona numa planilha antiga
  delete env.ss.named.PREV_SOBRA;
  userEdit(env, 'Previsão', 'B5', 3000);
  assert.equal(typeof env.ss.getRangeByName('PREV_SOBRA').getValue(), 'number');
});

test('credencial errada não salva nada', () => {
  const env = setup();
  assert.throws(() => env.ctx.salvarConfiguracao(form({ clientSecret: 'errado' })), /recusou/);
  assert.throws(() => env.ctx.salvarConfiguracao(form({ itemIds: 'abc' })), /Item ID inválido/);
  assert.equal(env.userProps.size, 0);
});

test('configurar → sincronizar → previsão, resumo e recorrentes', () => {
  const env = setup();
  const res = env.ctx.salvarConfiguracao(form());
  assert.equal(res.status, 'ok', JSON.stringify(res));
  assert.equal(env.triggers.length, 1);
  assert.equal(env.triggers[0].t.hours, 12);
  assert.ok(env.pluggy.calls.filter((c) => c.startsWith('/v2/transactions')).length > 2, 'paginou');

  const rows = txRows(env);
  assert.equal(rows.length, 9 + 13);
  const fatura = rows.find((r) => r[11] === 'd2');
  assert.equal(fatura[8], '2026-12'); // texto, não data
  assert.equal(fatura[9], '2/10');
  assert.equal(fatura[2], -100); // compra no cartão aparece como saída
  assert.equal(rows.find((r) => r[11] === 'f0')[6], 'interna');

  const prev = sheet(env, 'Previsão');
  const lines = prev.getRange('A10:B15').getValues().filter((r) => r[0]);
  const byLabel = Object.fromEntries(lines.map((r) => [r[0], r[1]]));
  assert.equal(byLabel['Fatura do cartão — parcelas'], 160); // TV 100 + sofá 60
  assert.equal(byLabel['Fatura do cartão — outras compras já lançadas'], 345); // 300 + 45 pendente
  assert.equal(byLabel['Débitos recorrentes na conta'], 1500);
  const total = env.ss.getRangeByName('PREV_TOTAL').getValue();
  assert.equal(total, byLabel['Total previsto para dez/2026']);
  assert.match(String(prev.getRange('A2').getValue()), /^Última sincronização/);
  assert.equal(prev.getRange('A20').getValue() instanceof Date, true); // parcela listada

  const rec = sheet(env, 'Recorrentes').getRange('A5:G6').getValues();
  assert.equal(rec[0][0], 'Imobiliaria');
  assert.equal(rec[0][6], false);

  const res2 = sheet(env, 'Resumo');
  assert.equal(env.ss.getRangeByName('RES_MES').getValue(), 'nov/2026');
  assert.ok(res2.getRange('A10').getValue());
  assert.equal(res2.charts.length, 2);
});

test('edições do usuário recalculam e são preservadas no próximo sync', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  const total0 = env.ss.getRangeByName('PREV_TOTAL').getValue();

  userEdit(env, 'Previsão', 'B6', false); // desliga a estimativa do cartão
  const total1 = env.ss.getRangeByName('PREV_TOTAL').getValue();
  assert.ok(total1 < total0, `${total1} < ${total0}`);

  userEdit(env, 'Recorrentes', 'G5', true); // ignora o aluguel
  assert.equal(env.ss.getRangeByName('PREV_TOTAL').getValue(), Math.round((total1 - 1500) * 100) / 100);

  // corrige a categoria de uma linha: vira transferência interna
  const sh = sheet(env, 'Transações');
  const idx = txRows(env).findIndex((r) => r[11] === 'o1');
  userEdit(env, 'Transações', `F${idx + 2}`, 'Transferência interna');
  assert.equal(sh.getRange(idx + 2, 7).getValue(), 'interna');

  userEdit(env, 'Previsão', 'B4', 'jan/2027');
  assert.match(String(sheet(env, 'Previsão').getRange('A18').getValue()), /jan\/2027/);

  // novo sync preserva categoria, ignorados e o mês escolhido
  env.ctx.sincronizarAgora();
  const rows = txRows(env);
  assert.equal(rows.find((r) => r[11] === 'o1')[5], 'Transferência interna');
  assert.equal(sheet(env, 'Recorrentes').getRange('G5').getValue(), true); // ignorado continua
  assert.equal(env.ss.getRangeByName('PREV_MES').getValue(), 'jan/2027'); // escolha mantida
});

test('parcela marcada como de outra pessoa sai de todos os meses e pode ser reativada', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  const prev = sheet(env, 'Previsão');
  const total0 = env.ss.getRangeByName('PREV_TOTAL').getValue();
  const inst = prev.getRange('A20:G21').getValues();
  assert.deepEqual(inst.map((r) => [r[1], r[2], r[5]]), [['TV 2/10', 100, false], ['Sofá 1/3', 60, false]]);
  assert.ok(inst[0][6], 'chave da compra na coluna oculta');
  assert.match(String(prev.getRange('A18').getValue()), /R\$ 160,00 \(2 parcelas\)/);

  userEdit(env, 'Previsão', 'F20', true); // a TV é de outra pessoa
  assert.equal(env.ss.getRangeByName('PREV_TOTAL').getValue(), Math.round((total0 - 100) * 100) / 100);
  assert.match(String(prev.getRange('A18').getValue()), /R\$ 60,00 \(1 parcela\) · R\$ 100,00 de outras pessoas/);
  const tv = txRows(env).filter((r) => /^TV/.test(r[1]));
  assert.deepEqual(tv.map((r) => [r[5], r[6]]), [['De outra pessoa', 'de outra pessoa'], ['De outra pessoa', 'de outra pessoa']]);
  // vale também para janeiro (parcela 3/10)
  userEdit(env, 'Previsão', 'B4', 'jan/2027');
  assert.equal(prev.getRange('F20').getValue(), true);
  assert.match(String(prev.getRange('A18').getValue()), /R\$ 0,00 \(0 parcelas\) · R\$ 100,00 de outras pessoas/);
  // sobrevive a um novo sync
  env.ctx.sincronizarAgora();
  assert.equal(prev.getRange('F20').getValue(), true);
  // desmarcar reativa todas as parcelas
  userEdit(env, 'Previsão', 'F20', false);
  assert.ok(txRows(env).filter((r) => /^TV/.test(r[1])).every((r) => r[5] === '' && r[6] === 'gasto'));
  userEdit(env, 'Previsão', 'B4', 'dez/2026');
  assert.equal(env.ss.getRangeByName('PREV_TOTAL').getValue(), total0);
});

test('pendente que some da origem é removida; histórico antigo fica', () => {
  const ds = dataset();
  const env = loadProject({ dataset: ds, now: NOW, pageSize: 50 });
  env.ctx.onOpen();
  lastEnv = env;
  env.ctx.salvarConfiguracao(form());
  ds.txs.card = ds.txs.card.filter((t) => t.id !== 'pend');
  ds.txs.bank = ds.txs.bank.filter((t) => t.id !== 'r0'); // lançada antiga que a API não devolve mais
  env.ctx.sincronizarAgora();
  const ids = txRows(env).map((r) => r[11]);
  assert.ok(!ids.includes('pend'));
  assert.ok(ids.includes('r0'));
});

test('segredo nunca vai para células nem volta ao diálogo', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  for (const sh of env.ss.getSheets()) {
    for (const v of sh.data.values()) assert.ok(!String(v).includes(SECRET), `segredo em ${sh.name}`);
  }
  const cfg = env.ctx.obterConfiguracao();
  assert.equal(cfg.hasSecret, true);
  assert.ok(!JSON.stringify(cfg).includes(SECRET));
  // deixar o secret em branco mantém o salvo
  assert.equal(env.ctx.salvarConfiguracao(form({ clientSecret: '' })).status, 'ok');
});

test('banco com erro não apaga dados e vira aviso', () => {
  const ds = dataset();
  const env = loadProject({ dataset: ds, now: NOW });
  env.ctx.onOpen();
  lastEnv = env;
  env.ctx.salvarConfiguracao(form());
  const before = txRows(env).length;
  const other = '99999999-2222-3333-4444-555555555555';
  env.userProps.set('PLUGGY_ITEM_IDS', `${ITEM},${other}`);
  env.ctx.sincronizarAgora();
  assert.equal(txRows(env).length, before);
  assert.equal(env.alerts.length, 1);
  assert.match(String(env.alerts[0][1]), /99999999/);
});

test('remover credenciais limpa propriedades e gatilho', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  env.ctx.removerCredenciais();
  assert.equal(env.userProps.size, 0);
  assert.equal(env.triggers.length, 0);
});
