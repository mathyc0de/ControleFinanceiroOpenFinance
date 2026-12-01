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
  const sh = sheet(env, '_transacoes');
  return sh.getRange(2, 1, sh.getLastRow() - 1, 20).getValues();
};

// topo da aba Faturas: detalhamento do mês atual (I4:K9), gastos do mês e "Resta no mês"
const monthLines = (env) => Object.fromEntries(sheet(env, 'Faturas').getRange('I4:K9').getValues()
  .filter((r) => r[0]).map((r) => [r[0], r[2]]));
const total = (env) => env.ss.getRangeByName('FAT_GASTOS_MES').getValue();
const remaining = (env) => env.ss.getRangeByName('FAT_RESTA').getValue();
const r2 = (x) => Math.round(x * 100) / 100;
const applyMarks = (env) => userEdit(env, 'Faturas', 'F3', true);

// blocos das faturas: atual (coluna A) e próxima (coluna I)
const ITEM_ROW = 22;
const block = (env, c0) => {
  const sh = sheet(env, 'Faturas');
  const lines = Object.fromEntries(sh.getRange(13, c0, 6, 3).getValues().filter((r) => r[0]).map((r) => [r[0], r[2]]));
  const items = sh.getRange(ITEM_ROW, c0, 30, 7).getValues().filter((r) => r[1]);
  return { title: sh.getRange(11, c0).getValue(), lines, items, itemsTitle: sh.getRange(20, c0).getValue() };
};
const COL = { 1: 'F', 9: 'N' };
const invRow = (env, c0, desc) => ITEM_ROW + block(env, c0).items.findIndex((r) => r[1] === desc);
const mark = (env, c0, desc, v) => userEdit(env, 'Faturas', `${COL[c0]}${invRow(env, c0, desc)}`, v);

test('planilha nova se monta sozinha no onOpen', () => {
  const env = setup();
  const names = env.ss.getSheets().map((s) => s.name);
  assert.deepEqual(names, ['Como começar', 'Faturas', 'Resumo', '_transacoes', '_contas', '_faturas', '_sync']);
  assert.ok(['_transacoes', '_contas', '_faturas', '_sync'].every((n) => sheet(env, n).hidden));
  assert.match(String(sheet(env, 'Faturas').getRange('I4').getValue()), /Configurar credenciais/);
  assert.equal(sheet(env, 'Faturas').getRange('A4').getValue(), 'Salário líquido mensal');
  // links do guia são texto com link (fórmula dependeria da localidade)
  const start = sheet(env, 'Como começar');
  assert.ok([...start.data.values()].every((v) => !String(v).startsWith('=')));
  assert.ok([...start.links.values()].includes('https://dashboard.pluggy.ai'));
  assert.ok(![...start.data.values()].some((v) => /Recorrentes|Previsão|Transações/.test(String(v))));
  assert.equal(remaining(env), 'informe o salário');
  // abrir de novo não recria nada
  env.ctx.onOpen();
  assert.equal(env.ss.getSheets().length, 7);
});

test('resta no mês = salário − gastos do mês e reage ao salário', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  assert.equal(remaining(env), 'informe o salário');
  userEdit(env, 'Faturas', 'C4', 5000);
  assert.equal(remaining(env), r2(5000 - total(env)));
});

test('planilha da versão anterior (Previsão + Transações) migra ao abrir, sem perder nada', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  const before = txRows(env);
  // monta o layout antigo: "Transações" visível, Previsão com salário e uma marcação
  // pendente, Faturas sem o bloco do salário (com outra marcação pendente), nomes PREV_*
  const tx = sheet(env, '_transacoes');
  tx.setName('Transações');
  tx.hidden = false;
  tx.set(1, 21, '');  // coluna nova que faltava
  const prev = env.ss.insertSheet('Previsão', 1);
  prev.set(5, 2, 4000);
  prev.set(21, 6, true);
  prev.set(21, 7, 'card|2026-10-13|10|tv');  // TV parcelada: chave da compra
  env.ss.setNamedRange('PREV_SALARIO', prev.getRange('B5'));
  env.ss.setNamedRange('PREV_SOBRA', prev.getRange('E4'));
  env.ss.deleteSheet(sheet(env, 'Faturas'));
  const oldInv = env.ss.insertSheet('Faturas', 2);
  oldInv.set(16, 6, true);
  oldInv.set(16, 7, 'id:s2');  // compra à vista da fatura atual
  sheet(env, 'Como começar').set(5, 1, '=HYPERLINK("https://meu.pluggy.ai","Abra meu.pluggy.ai")');
  env.ss.insertSheet('Recorrentes').set(1, 1, '🔁 Débitos recorrentes na conta');

  env.ctx.onOpen();
  assert.deepEqual(env.ss.getSheets().map((s) => s.name),
    ['Como começar', 'Faturas', 'Resumo', '_transacoes', '_contas', '_faturas', '_sync']);
  assert.ok(sheet(env, '_transacoes').hidden);
  assert.equal(sheet(env, '_transacoes').get(1, 21), 'purchaseDate');
  assert.equal(txRows(env).length, before.length);
  const cat = (id) => txRows(env).find((r) => r[11] === id)[5];
  assert.deepEqual([cat('d2'), cat('j1'), cat('s2'), cat('d1')],
    ['De outra pessoa', 'De outra pessoa', 'De outra pessoa', '']);
  assert.equal(env.ss.getRangeByName('PREV_SALARIO'), null);
  assert.equal(env.ss.getRangeByName('PREV_SOBRA'), null);
  assert.equal(env.ss.getRangeByName('FAT_SALARIO').getValue(), 4000);
  assert.equal(remaining(env), r2(4000 - total(env)));
  assert.equal(sheet(env, 'Faturas').getRange('A4').getValue(), 'Salário líquido mensal');
  assert.equal(env.ss.getSheetByName('Recorrentes'), null);
  assert.equal(sheet(env, 'Como começar').links.get('5:1'), 'https://meu.pluggy.ai');
  // abrir de novo não mexe em nada
  env.ctx.onOpen();
  assert.equal(env.ss.getRangeByName('FAT_SALARIO').getValue(), 4000);
  assert.equal(txRows(env).length, before.length);
});

test('aba "Recorrentes" criada pelo usuário não é apagada', () => {
  const env = setup();
  env.ss.insertSheet('Recorrentes').set(1, 1, 'minhas anotações');
  env.ctx.onOpen();
  assert.ok(env.ss.getSheetByName('Recorrentes'));
});

test('credencial errada não salva nada', () => {
  const env = setup();
  assert.throws(() => env.ctx.salvarConfiguracao(form({ clientSecret: 'errado' })), /recusou/);
  assert.throws(() => env.ctx.salvarConfiguracao(form({ itemIds: 'abc' })), /Item ID inválido/);
  assert.equal(env.userProps.size, 0);
});

test('configurar → sincronizar → mês atual, faturas e resumo', () => {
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

  // mês atual (nov): fatura que vence em nov + conta já gasta + estimativa do resto do mês
  const lines = monthLines(env);
  assert.equal(lines['Fatura do cartão — parcelas'], 0);
  assert.equal(lines['Fatura do cartão — outras compras já lançadas'], 900);
  assert.equal(lines['Gastos na conta já feitos'], 1500);
  assert.equal(lines['Gastos na conta — estimativa até o fim do mês (estimativa)'], 510); // 1530 × 10/30
  assert.equal(total(env), 2910);
  assert.match(String(sheet(env, 'Faturas').getRange('A2').getValue()), /^Última sincronização/);

  const res2 = sheet(env, 'Resumo');
  assert.equal(env.ss.getRangeByName('RES_MES').getValue(), 'nov/2026');
  assert.ok(res2.getRange('A10').getValue());
  assert.equal(res2.charts.length, 2);
});

test('edições do usuário recalculam e são preservadas no próximo sync', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  const total0 = total(env);

  // a compra à vista da fatura atual foi para outra pessoa: sai dos gastos do mês
  mark(env, 1, 'Compra', true);
  applyMarks(env);
  assert.equal(total(env), r2(total0 - 900));
  assert.match(String(block(env, 1).itemsTitle), /R\$ 900,00 de outras pessoas/);

  // corrige a categoria de uma linha na aba de transações (oculta): vira interna
  const sh = sheet(env, '_transacoes');
  const idx = txRows(env).findIndex((r) => r[11] === 'o1');
  userEdit(env, '_transacoes', `F${idx + 2}`, 'Transferência interna');
  assert.equal(sh.getRange(idx + 2, 7).getValue(), 'interna');

  // novo sync preserva categorias e marcas
  env.ctx.sincronizarAgora();
  const rows = txRows(env);
  assert.equal(rows.find((r) => r[11] === 'o1')[5], 'Transferência interna');
  assert.equal(rows.find((r) => r[11] === 's2')[5], 'De outra pessoa');
  assert.equal(rows.find((r) => r[11] === 's1')[5], ''); // só a compra marcada
  assert.equal(block(env, 1).items.find((r) => r[1] === 'Compra')[5], true);
});

test('parcela de outra pessoa sai de todos os meses; compra à vista marca só ela', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  assert.deepEqual(block(env, 9).items.map((r) => [r[1], r[2]]),
    [['Sofá 1/3', 60], ['TV 2/10', 100], ['Compra pendente', 45], ['Compra', 300]]);
  assert.ok(block(env, 9).items.every((r) => r[6]), 'chave na coluna oculta');

  mark(env, 9, 'TV 2/10', true); // a TV é de outra pessoa
  applyMarks(env);
  assert.equal(block(env, 9).lines['Parcelas'], 60);
  assert.equal(block(env, 9).lines['De outras pessoas (fora do total)'], 100);
  const tv = txRows(env).filter((r) => /^TV/.test(r[1]));
  assert.deepEqual(tv.map((r) => [r[5], r[6]]), [['De outra pessoa', 'de outra pessoa'], ['De outra pessoa', 'de outra pessoa']]);

  mark(env, 9, 'Compra', true); // compra à vista: só ela
  applyMarks(env);
  assert.equal(txRows(env).filter((r) => r[5] === 'De outra pessoa').length, 3);

  // sobrevive a um novo sync; desmarcar reativa todas as parcelas
  env.ctx.sincronizarAgora();
  assert.equal(block(env, 9).items.find((r) => r[1] === 'TV 2/10')[5], true);
  mark(env, 9, 'TV 2/10', false);
  mark(env, 9, 'Compra', false);
  applyMarks(env);
  assert.ok(txRows(env).filter((r) => /^TV/.test(r[1])).every((r) => r[5] === '' && r[6] === 'gasto'));
  assert.equal(block(env, 9).lines['Parcelas'], 160);
});

test('caixas são marcadas em lote e aplicadas de uma vez', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  const inv = sheet(env, 'Faturas');
  assert.equal(inv.getRange('E3').getValue(), 'Aplicar marcações →');
  mark(env, 9, 'TV 2/10', true);
  mark(env, 9, 'Sofá 1/3', true);
  // nada recalculado ainda: só sinaliza a pendência
  assert.equal(block(env, 9).lines['Parcelas'], 160);
  assert.equal(inv.getRange('E3').getValue(), '⏳ Aplicar marcações →');
  assert.ok(txRows(env).every((r) => r[5] === ''));
  applyMarks(env);
  assert.equal(block(env, 9).lines['Parcelas'], 0);
  assert.equal(inv.getRange('E3').getValue(), 'Aplicar marcações →');
  assert.equal(inv.getRange('F3').getValue(), false); // a caixa "Aplicar" volta a ficar desmarcada
  assert.equal(txRows(env).filter((r) => r[5] === 'De outra pessoa').length, 3); // TV 2/10, 3/10 e sofá
});

test('marcação pendente não se perde ao mudar o salário nem ao sincronizar', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  mark(env, 9, 'TV 2/10', true);
  userEdit(env, 'Faturas', 'C4', 3000); // mudar o salário aplica antes de redesenhar
  assert.equal(txRows(env).find((r) => r[11] === 'j1')[5], 'De outra pessoa');
  mark(env, 9, 'TV 2/10', false);
  env.ctx.sincronizarAgora(); // sync também aplica
  assert.ok(txRows(env).filter((r) => /^TV/.test(r[1])).every((r) => r[5] === ''));
});

test('aba Faturas: fatura atual (fechada) e próxima (aberta) lado a lado', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  const atual = block(env, 1);
  assert.equal(atual.title, 'Fatura atual — vence em nov/2026 (fechada em 01/11)');
  assert.deepEqual(atual.lines, { 'Parcelas': 0, 'Outras compras já lançadas': 900, 'Total': 900,
    'Total oficial da fatura (banco)': 1000 });
  assert.deepEqual(atual.items.map((r) => [r[1], r[2]]), [['Compra', 900]]);
  const prox = block(env, 9);
  assert.equal(prox.title, 'Próxima fatura — vence em dez/2026 (aberta, fecha em 01/12)');
  assert.deepEqual(prox.lines, { 'Parcelas': 160, 'Outras compras já lançadas': 345,
    'Compras que ainda vão entrar (estimativa)': 330, 'Total previsto': 835 });
  assert.deepEqual(prox.items.map((r) => [r[1], r[3], r[5]]),
    [['Sofá 1/3', '1/3', false], ['TV 2/10', '2/10', false], ['Compra pendente', '', false], ['Compra', '', false]]);
  assert.match(prox.itemsTitle, /^Itens: R\$ 505,00 \(4 itens\)$/);
  assert.equal(sheet(env, 'Faturas').getRange(`A${ITEM_ROW}`).getValue() instanceof Date, true);
});

test('planilha existente ganha a aba Faturas sem pular para "Como começar"', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  env.ss.deleteSheet(sheet(env, 'Faturas'));
  env.ss.active = null;
  env.ctx.onOpen();
  assert.ok(sheet(env, 'Faturas'));
  assert.equal(env.ss.active, null);
  assert.equal(block(env, 9).lines['Parcelas'], 160);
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

test('banco sem contas ou desatualizado aparece como aviso na planilha, mesmo no sync automático', () => {
  const ds = dataset();
  const other = '99999999-2222-3333-4444-555555555555';
  ds.items[other] = { id: other, status: 'OUTDATED', executionStatus: 'ERROR', lastUpdatedAt: '2026-11-01T10:00:00Z',
    connector: { name: 'MeuPluggy' } };
  const env = loadProject({ dataset: ds, now: NOW });
  env.ctx.onOpen();
  lastEnv = env;
  env.ctx.salvarConfiguracao(form());
  env.userProps.set('PLUGGY_ITEM_IDS', `${ITEM},${other}`);
  env.ctx.syncAgendado();  // status 'partial': não lança, e não há alerta
  const status = String(sheet(env, 'Faturas').getRange('A2').getValue());
  assert.match(status, /⚠ Banco 99999999…: a última atualização no Meu Pluggy falhou/);
  assert.match(status, /nenhuma conta compartilhada/);
  const test = env.ctx.testarConexao(form({ itemIds: `${ITEM},${other}` }));
  assert.equal(test[0].warnings.length, 0);
  assert.equal(test[1].warnings.length, 2);
});

test('conta com erro não derruba as outras contas do mesmo banco', () => {
  const ds = dataset();
  ds.failTxs = { card: true };
  const env = loadProject({ dataset: ds, now: NOW });
  env.ctx.onOpen();
  lastEnv = env;
  const res = env.ctx.salvarConfiguracao(form());
  assert.equal(res.status, 'partial');
  assert.match(res.errors.join(), /Banco X, conta .*falha simulada/);
  assert.ok(txRows(env).some((r) => r.includes('bank')));
  assert.ok(!txRows(env).some((r) => r.includes('card')));
});

test('cartão sem nenhuma transação, com limite usado, vira aviso', () => {
  const ds = dataset();
  ds.accounts[ITEM].push({ id: 'card2', type: 'CREDIT', subtype: 'CREDIT_CARD', name: 'Exemplo', balance: 300, creditData: {} });
  const env = loadProject({ dataset: ds, now: NOW });
  env.ctx.onOpen();
  lastEnv = env;
  const res = env.ctx.salvarConfiguracao(form());
  assert.equal(res.status, 'partial');
  assert.match(res.errors.join(), /Banco X, Cartão · Exemplo: .*não enviou nenhuma compra/);
});

test('remover credenciais limpa propriedades e gatilho', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  env.ctx.removerCredenciais();
  assert.equal(env.userProps.size, 0);
  assert.equal(env.triggers.length, 0);
});
