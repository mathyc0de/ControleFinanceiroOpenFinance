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

const linesOf = (env) => Object.fromEntries(sheet(env, 'Previsão').getRange('A10:B16').getValues()
  .filter((r) => r[0]).map((r) => [r[0], r[1]]));
const itemRows = (env) => sheet(env, 'Previsão').getRange('A21:G40').getValues().filter((r) => r[1]);
const itemRow = (env, desc) => 21 + itemRows(env).findIndex((r) => r[1] === desc);
const total = (env) => env.ss.getRangeByName('PREV_TOTAL').getValue();
const r2 = (x) => Math.round(x * 100) / 100;
const applyMarks = (env) => userEdit(env, 'Previsão', 'F19', true);

test('planilha nova se monta sozinha no onOpen', () => {
  const env = setup();
  const names = env.ss.getSheets().map((s) => s.name);
  assert.deepEqual(names, ['Como começar', 'Previsão', 'Faturas', 'Resumo', 'Transações', '_contas', '_faturas', '_sync']);
  assert.ok(['_contas', '_faturas', '_sync'].every((n) => sheet(env, n).hidden));
  assert.equal(env.ss.getRangeByName('PREV_MES').getValue(), 'nov/2026'); // mês atual é o padrão
  assert.match(String(sheet(env, 'Previsão').getRange('A10').getValue()), /Configurar credenciais/);
  // links do guia são texto com link (fórmula dependeria da localidade)
  const start = sheet(env, 'Como começar');
  assert.ok([...start.data.values()].every((v) => !String(v).startsWith('=')));
  assert.ok([...start.links.values()].includes('https://dashboard.pluggy.ai'));
  assert.ok(![...start.data.values()].some((v) => /Recorrentes/.test(String(v))));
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
  assert.equal(env.ss.getRangeByName('PREV_SOBRA').getValue(), r2(5000 - total(env)));
});

test('planilha montada por versões antigas é consertada ao abrir', () => {
  const env = setup();
  // layout antigo: fórmulas com vírgula, sem PREV_SOBRA, sem purchaseDate, lista de parcelas,
  // aba Recorrentes e guia desatualizado
  delete env.ss.named.PREV_SOBRA;
  sheet(env, 'Previsão').set(4, 5, '=IF(N(B5)>0, N(B5)-N(E5), "informe o salário")');
  sheet(env, 'Previsão').set(7, 1, 'Incluir outros gastos da conta (Pix, débito)');
  sheet(env, 'Previsão').set(20, 4, 'Parcela');
  sheet(env, 'Como começar').set(5, 1, '=HYPERLINK("https://meu.pluggy.ai","Abra meu.pluggy.ai")');
  sheet(env, 'Como começar').set(22, 1, '• Em Recorrentes, marque "Ignorar" no que não é gasto fixo de verdade.');
  sheet(env, 'Transações').set(1, 21, '');
  env.ss.insertSheet('Recorrentes').set(1, 1, '🔁 Débitos recorrentes na conta');
  env.ctx.onOpen();
  assert.equal(env.ss.getSheetByName('Recorrentes'), null);
  assert.equal(sheet(env, 'Transações').get(1, 21), 'purchaseDate');
  assert.equal(sheet(env, 'Previsão').get(20, 4), 'Origem');
  assert.equal(sheet(env, 'Previsão').get(7, 1), 'Estimar gastos futuros na conta (Pix, débito)');
  const start = sheet(env, 'Como começar');
  assert.ok(![...start.data.values()].some((v) => /Recorrentes|HYPERLINK/.test(String(v))));
  assert.equal(start.links.get('5:1'), 'https://meu.pluggy.ai');
  env.ctx.salvarConfiguracao(form());
  assert.equal(env.ss.getRangeByName('PREV_SOBRA').getValue(), 'informe o salário');
  // onEdit direto (sem passar pelo onOpen) também funciona numa planilha antiga
  delete env.ss.named.PREV_SOBRA;
  userEdit(env, 'Previsão', 'B5', 3000);
  assert.equal(typeof env.ss.getRangeByName('PREV_SOBRA').getValue(), 'number');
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

test('configurar → sincronizar → mês atual, próximo mês e resumo', () => {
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
  const prev = sheet(env, 'Previsão');
  assert.equal(prev.getRange('D4').getValue(), 'Resta no mês');
  let byLabel = linesOf(env);
  assert.equal(byLabel['Fatura do cartão — parcelas'], 0);
  assert.equal(byLabel['Fatura do cartão — outras compras já lançadas'], 900);
  assert.equal(byLabel['Gastos na conta já feitos'], 1500);
  assert.equal(byLabel['Gastos na conta — estimativa até o fim do mês'], 510); // 1530 × 10/30
  assert.equal(total(env), byLabel['Total do mês (nov/2026)']);
  assert.equal(total(env), 2910);
  assert.match(String(prev.getRange('A2').getValue()), /^Última sincronização/);
  assert.match(String(prev.getRange('A19').getValue()), /Gastos de nov\/2026 já lançados: R\$ 2\.400,00 \(2 itens\)/);
  assert.deepEqual(itemRows(env).map((r) => [r[1], r[2], r[3], r[5]]), [
    ['Transferência enviada pelo Pix|Imobiliaria', 1500, 'Conta', false],
    ['Compra', 900, 'Cartão', false],
  ]);
  assert.equal(prev.getRange('A21').getValue() instanceof Date, true);

  // próximo mês (dez)
  userEdit(env, 'Previsão', 'B4', 'dez/2026');
  assert.equal(prev.getRange('D4').getValue(), 'Sobra prevista');
  byLabel = linesOf(env);
  assert.equal(byLabel['Fatura do cartão — parcelas'], 160); // TV 100 + sofá 60
  assert.equal(byLabel['Fatura do cartão — outras compras já lançadas'], 345); // 300 + 45 pendente
  assert.equal(byLabel['Fatura do cartão — compras que ainda vão entrar'], 330);
  assert.equal(byLabel['Gastos na conta — estimativa'], 1530);
  assert.ok(!('Gastos na conta já feitos' in byLabel));
  assert.match(String(prev.getRange('A19').getValue()), /R\$ 505,00 \(4 itens\)/);
  assert.equal(itemRows(env).find((r) => r[1] === 'TV 2/10')[3], 'Cartão · parcela 2/10');

  const res2 = sheet(env, 'Resumo');
  assert.equal(env.ss.getRangeByName('RES_MES').getValue(), 'nov/2026');
  assert.ok(res2.getRange('A10').getValue());
  assert.equal(res2.charts.length, 2);
});

test('edições do usuário recalculam e são preservadas no próximo sync', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  const total0 = total(env);

  userEdit(env, 'Previsão', 'B7', false); // desliga a estimativa da conta
  assert.equal(total(env), r2(total0 - 510));

  // o aluguel deste mês foi pago para outra pessoa: Pix marcado sai da conta
  userEdit(env, 'Previsão', `F${itemRow(env, 'Transferência enviada pelo Pix|Imobiliaria')}`, true);
  applyMarks(env);
  assert.equal(total(env), r2(total0 - 510 - 1500));
  assert.match(String(sheet(env, 'Previsão').getRange('A19').getValue()), /R\$ 1\.500,00 de outras pessoas/);

  // corrige a categoria de uma linha: vira transferência interna
  const sh = sheet(env, 'Transações');
  const idx = txRows(env).findIndex((r) => r[11] === 'o1');
  userEdit(env, 'Transações', `F${idx + 2}`, 'Transferência interna');
  assert.equal(sh.getRange(idx + 2, 7).getValue(), 'interna');

  userEdit(env, 'Previsão', 'B4', 'jan/2027');
  assert.match(String(sheet(env, 'Previsão').getRange('A19').getValue()), /jan\/2027/);

  // novo sync preserva categorias, marcas e o mês escolhido
  env.ctx.sincronizarAgora();
  const rows = txRows(env);
  assert.equal(rows.find((r) => r[11] === 'o1')[5], 'Transferência interna');
  assert.equal(rows.find((r) => r[11] === 'r3')[5], 'De outra pessoa');
  assert.equal(rows.find((r) => r[11] === 'r2')[5], ''); // só o Pix marcado, não os outros aluguéis
  assert.equal(env.ss.getRangeByName('PREV_MES').getValue(), 'jan/2027');
});

test('parcela de outra pessoa sai de todos os meses; compra à vista marca só ela', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  userEdit(env, 'Previsão', 'B4', 'dez/2026');
  const prev = sheet(env, 'Previsão');
  const total0 = total(env);
  assert.deepEqual(itemRows(env).map((r) => [r[1], r[2]]),
    [['Sofá 1/3', 60], ['TV 2/10', 100], ['Compra pendente', 45], ['Compra', 300]]);
  assert.ok(itemRows(env).every((r) => r[6]), 'chave na coluna oculta');

  userEdit(env, 'Previsão', `F${itemRow(env, 'TV 2/10')}`, true); // a TV é de outra pessoa
  applyMarks(env);
  assert.equal(total(env), r2(total0 - 100));
  assert.match(String(prev.getRange('A19').getValue()), /R\$ 405,00 \(3 itens\) · R\$ 100,00 de outras pessoas/);
  const tv = txRows(env).filter((r) => /^TV/.test(r[1]));
  assert.deepEqual(tv.map((r) => [r[5], r[6]]), [['De outra pessoa', 'de outra pessoa'], ['De outra pessoa', 'de outra pessoa']]);

  userEdit(env, 'Previsão', `F${itemRow(env, 'Compra')}`, true); // compra à vista: só ela
  applyMarks(env);
  assert.equal(total(env), r2(total0 - 100 - 300));
  assert.equal(txRows(env).filter((r) => r[5] === 'De outra pessoa').length, 3);

  // vale também para janeiro (parcela 3/10)
  userEdit(env, 'Previsão', 'B4', 'jan/2027');
  assert.equal(prev.getRange(`F${itemRow(env, 'TV 3/10')}`).getValue(), true);
  assert.match(String(prev.getRange('A19').getValue()), /R\$ 0,00 \(0 itens\) · R\$ 100,00 de outras pessoas/);
  // sobrevive a um novo sync
  env.ctx.sincronizarAgora();
  assert.equal(prev.getRange(`F${itemRow(env, 'TV 3/10')}`).getValue(), true);
  // desmarcar reativa todas as parcelas
  userEdit(env, 'Previsão', `F${itemRow(env, 'TV 3/10')}`, false);
  applyMarks(env);
  assert.ok(txRows(env).filter((r) => /^TV/.test(r[1])).every((r) => r[5] === '' && r[6] === 'gasto'));
  userEdit(env, 'Previsão', 'B4', 'dez/2026');
  userEdit(env, 'Previsão', `F${itemRow(env, 'Compra')}`, false);
  applyMarks(env);
  assert.equal(total(env), total0);
});

test('caixas são marcadas em lote e aplicadas de uma vez', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  userEdit(env, 'Previsão', 'B4', 'dez/2026');
  const prev = sheet(env, 'Previsão');
  const total0 = total(env);
  assert.equal(prev.getRange('E19').getValue(), 'Aplicar marcações →');
  userEdit(env, 'Previsão', `F${itemRow(env, 'TV 2/10')}`, true);
  userEdit(env, 'Previsão', `F${itemRow(env, 'Sofá 1/3')}`, true);
  // nada recalculado ainda: só sinaliza a pendência
  assert.equal(total(env), total0);
  assert.equal(prev.getRange('E19').getValue(), '⏳ Aplicar marcações →');
  assert.ok(txRows(env).every((r) => r[5] === ''));
  applyMarks(env);
  assert.equal(total(env), r2(total0 - 160));
  assert.equal(prev.getRange('E19').getValue(), 'Aplicar marcações →');
  assert.equal(prev.getRange('F19').getValue(), false); // a caixa "Aplicar" volta a ficar desmarcada
  assert.equal(txRows(env).filter((r) => r[5] === 'De outra pessoa').length, 3); // TV 2/10, 3/10 e sofá
});

test('marcação pendente não se perde ao trocar o mês nem ao sincronizar', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  userEdit(env, 'Previsão', 'B4', 'dez/2026');
  userEdit(env, 'Previsão', `F${itemRow(env, 'TV 2/10')}`, true);
  userEdit(env, 'Previsão', 'B4', 'jan/2027'); // troca de mês aplica antes de redesenhar
  assert.equal(sheet(env, 'Previsão').getRange(`F${itemRow(env, 'TV 3/10')}`).getValue(), true);
  userEdit(env, 'Previsão', `F${itemRow(env, 'TV 3/10')}`, false);
  env.ctx.sincronizarAgora(); // sync também aplica
  assert.ok(txRows(env).filter((r) => /^TV/.test(r[1])).every((r) => r[5] === ''));
});

const block = (env, c0) => {
  const sh = sheet(env, 'Faturas');
  const lines = Object.fromEntries(sh.getRange(7, c0, 6, 3).getValues().filter((r) => r[0]).map((r) => [r[0], r[2]]));
  const items = sh.getRange(16, c0, 30, 7).getValues().filter((r) => r[1]);
  return { title: sh.getRange(5, c0).getValue(), lines, items, itemsTitle: sh.getRange(14, c0).getValue() };
};
const COL = { 1: 'F', 9: 'N' };
const invRow = (env, c0, desc) => 16 + block(env, c0).items.findIndex((r) => r[1] === desc);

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
});

test('Faturas: marcação em lote também vale na Previsão (e a caixa mudada vence a desatualizada)', () => {
  const env = setup();
  env.ctx.salvarConfiguracao(form());
  userEdit(env, 'Previsão', 'B4', 'dez/2026'); // Previsão também lista a TV (desmarcada)
  const total0 = total(env);
  userEdit(env, 'Faturas', `N${invRow(env, 9, 'TV 2/10')}`, true);
  assert.equal(sheet(env, 'Faturas').getRange('E3').getValue(), '⏳ Aplicar marcações →');
  assert.equal(total(env), total0); // ainda pendente
  userEdit(env, 'Faturas', 'F3', true); // aplica
  assert.equal(total(env), r2(total0 - 100));
  assert.equal(block(env, 9).lines['De outras pessoas (fora do total)'], 100);
  assert.equal(block(env, 9).lines['Parcelas'], 60);
  assert.equal(sheet(env, 'Previsão').getRange(`F${itemRow(env, 'TV 2/10')}`).getValue(), true);
  assert.equal(sheet(env, 'Faturas').getRange('F3').getValue(), false);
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
