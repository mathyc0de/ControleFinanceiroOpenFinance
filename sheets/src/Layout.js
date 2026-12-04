/**
 * Cria as abas e o layout fixo (títulos, entradas, formatos, intervalos nomeados).
 * Idempotente: só monta o que estiver faltando e conserta layouts de versões
 * anteriores (repairLayout_). Roda no onOpen, então uma cópia nova se monta sozinha.
 */

var NAMED = {
  SALARY: 'FAT_SALARIO',
  TOTAL: 'FAT_GASTOS_MES',
  REMAINING: 'FAT_RESTA',
  SUMMARY_MONTH: 'RES_MES',
};

// Faturas: no topo, salário e "Resta no mês" (com o detalhamento à direita); abaixo,
// fatura atual (bloco A–G) e próxima (bloco I–O), lado a lado.
var FT = {
  STATUS: 'A2', APPLY_LABEL: 'E3', APPLY: 'F3',
  APPLY_IDLE: 'Aplicar marcações →', APPLY_PENDING: '⏳ Aplicar marcações →',
  MONTH_ROW: 4, MONTH_LABELS: [['Salário líquido mensal'], ['Gastos do mês'], ['Resta no mês']],
  SALARY: 'C4', TOTAL: 'C5', REMAINING: 'C6',
  MONTH_LINES_ROW: 4, MONTH_LINES_COL: 9, MONTH_LINES_MAX: 6,
  TITLE_ROW: 11, LINES_ROW: 13, LINES_MAX: 6,
  ITEM_TITLE_ROW: 20, ITEM_ROW: 22, ITEM_MAX: 300, BLOCKS: [1, 9],
  HEADERS: ['Data', 'Descrição', 'Valor', 'Parcela', 'Categoria', 'É de outra pessoa?', 'chave'],
};

/**
 * Layouts de versões anteriores, só para migrar: a aba Previsão (removida), a aba
 * Transações (virou "_transacoes", oculta) e a Faturas sem o bloco do salário.
 */
var LEGACY = {
  FORECAST: 'Previsão', TX: 'Transações',
  FORECAST_SALARY: 'B5', FORECAST_ITEM_ROW: 21, FORECAST_ITEM_MAX: 400,
  INVOICES_ITEM_ROW: 16,
  NAMED: ['PREV_MES', 'PREV_SALARIO', 'PREV_ESTIMAR_CARTAO', 'PREV_OUTROS_CONTA', 'PREV_TOTAL', 'PREV_SOBRA'],
};
// Resumo
var SM = {
  STATUS: 'A2', KPI_ROW: 4, CAT_TITLE: 8, CAT_ROW: 10, CAT_MAX: 30,
  TOP_TITLE: 42, TOP_ROW: 44, TOP_MAX: 10,
  SERIES_TITLE: 56, SERIES_ROW: 58, SERIES_N: 12,
  CHECK_TITLE: 72, CHECK_ROW: 74, CHECK_MAX: 36,
};
/** Título da aba "Recorrentes" de versões antigas (removida). */
var OLD_RECURRING_TITLE = '🔁 Débitos recorrentes na conta';

var COLOR = { HEADER_BG: '#f1f3f4', MUTED: '#666666', BLUE: '#257de0', ORANGE: '#f47230' };

function ensureSheets(ss) {
  ss = ss || SpreadsheetApp.getActive();
  var created = [];
  var migrated = migrateLegacy_(ss);
  var builders = [
    [SHEET.START, setupStartSheet_],
    [SHEET.INVOICES, setupInvoicesSheet_],
    [SHEET.SUMMARY, setupSummarySheet_],
    [SHEET.TX, setupTxSheet_],
    [SHEET.ACCOUNTS, setupHiddenSheet_],
    [SHEET.BILLS, setupHiddenSheet_],
    [SHEET.LOG, setupHiddenSheet_],
  ];
  if (builders.every(function (b) { return ss.getSheetByName(b[0]); })) {
    repairLayout_(ss);
    if (migrated.salary !== null) ss.getRangeByName(NAMED.SALARY).setValue(migrated.salary);
    return created;
  }

  ss.setSpreadsheetLocale('pt_BR');
  ss.setSpreadsheetTimeZone('America/Sao_Paulo');
  builders.forEach(function (b, i) {
    var sh = ss.getSheetByName(b[0]);
    if (!sh) {
      sh = ss.insertSheet(b[0], Math.min(i, ss.getSheets().length));
      b[1](ss, sh);
      created.push(b[0]);
    }
  });
  // remove a aba padrão vazia de uma planilha nova
  ['Sheet1', 'Página1', 'Planilha1'].forEach(function (name) {
    var sh = ss.getSheetByName(name);
    if (sh && sh.getLastRow() === 0 && ss.getSheets().length > 1) ss.deleteSheet(sh);
  });
  if (created.length < builders.length) repairLayout_(ss);  // planilha existente ganhou aba nova
  if (migrated.salary !== null) ss.getRangeByName(NAMED.SALARY).setValue(migrated.salary);
  return created;
}

function setNamed_(ss, name, range) {
  if (ss.getRangeByName(name)) ss.removeNamedRange(name);
  ss.setNamedRange(name, range);
}

/**
 * Migra planilhas de versões anteriores (idempotente):
 * - "Transações" vira "_transacoes", oculta (dados e "Minha categoria" ficam);
 * - a Previsão é apagada, levando o salário para a Faturas;
 * - a Faturas sem o bloco do salário é refeita.
 * Marcações pendentes das listas antigas são aplicadas antes de apagar.
 * Devolve { salary } (null se não havia salário para levar).
 */
function migrateLegacy_(ss) {
  var out = { salary: null };
  var oldTx = ss.getSheetByName(LEGACY.TX);
  if (oldTx && !ss.getSheetByName(SHEET.TX)) {
    var f = oldTx.getFilter();
    if (f) f.remove();
    oldTx.setName(SHEET.TX);
    oldTx.hideSheet();
  }
  var fc = ss.getSheetByName(LEGACY.FORECAST);
  var inv = ss.getSheetByName(SHEET.INVOICES);
  var oldInv = inv && inv.getRange(FT.MONTH_ROW, 1).getValue() !== FT.MONTH_LABELS[0][0];
  if (!fc && !oldInv) return out;

  var marks = {};
  var add = function (rows) {
    rows.forEach(function (v) {
      if (v[1]) (marks[String(v[1])] = marks[String(v[1])] || []).push(v[0] === true);
    });
  };
  if (fc) add(fc.getRange(LEGACY.FORECAST_ITEM_ROW, 6, LEGACY.FORECAST_ITEM_MAX, 2).getValues());
  if (oldInv) {
    FT.BLOCKS.forEach(function (c0) {
      add(inv.getRange(LEGACY.INVOICES_ITEM_ROW, c0 + 5, FT.ITEM_MAX, 2).getValues());
    });
  }
  if (Object.keys(marks).length && ss.getSheetByName(SHEET.TX)) applyThirdPartyMarks_(ss, marks);

  if (fc) {
    var salary = Number(fc.getRange(LEGACY.FORECAST_SALARY).getValue());
    if (salary > 0) out.salary = salary;
    LEGACY.NAMED.forEach(function (n) { if (ss.getRangeByName(n)) ss.removeNamedRange(n); });
    ss.deleteSheet(fc);
  }
  if (oldInv) {
    if (out.salary === null && ss.getRangeByName(NAMED.SALARY)) {
      var s = Number(ss.getRangeByName(NAMED.SALARY).getValue());
      if (s > 0) out.salary = s;
    }
    ss.deleteSheet(inv);
  }
  return out;
}

function linkText_(text, url) {
  return SpreadsheetApp.newRichTextValue().setText(text).setLinkUrl(url).build();
}

function txRules_(sh) {
  var area = sh.getRange('A2:K');
  return [
    SpreadsheetApp.newConditionalFormatRule().whenFormulaSatisfied('=$G2="interna"')
      .setFontColor('#9aa0a6').setRanges([area]).build(),
    SpreadsheetApp.newConditionalFormatRule().whenFormulaSatisfied('=$G2="de outra pessoa"')
      .setFontColor('#9aa0a6').setRanges([area]).build(),
    SpreadsheetApp.newConditionalFormatRule().whenFormulaSatisfied('=$H2="Pendente"')
      .setItalic(true).setRanges([area]).build(),
  ];
}

/**
 * Conserta planilhas montadas por versões anteriores (idempotente e barato):
 * colunas novas, a aba de transações visível, a aba Recorrentes (removida) e o
 * guia desatualizado.
 */
function repairLayout_(ss) {
  var tx = ss.getSheetByName(SHEET.TX);
  if (tx) {
    if (tx.getRange(1, TX_NCOLS).getValue() !== TX_HEADERS[TX_NCOLS - 1]) {
      header_(tx.getRange(1, 1, 1, TX_NCOLS).setValues([TX_HEADERS]));
      tx.hideColumns(TX_VISIBLE + 1, TX_NCOLS - TX_VISIBLE);
    }
    tx.setConditionalFormatRules(txRules_(tx));
    if (!tx.isSheetHidden()) tx.hideSheet();
  }
  var rec = ss.getSheetByName(SHEET.RECURRING);
  if (rec && rec.getRange('A1').getValue() === OLD_RECURRING_TITLE) ss.deleteSheet(rec);
  var start = ss.getSheetByName(SHEET.START);
  if (start) {
    var lines = guideLines_();
    var current = start.getRange(1, 1, lines.length + 5, 1).getValues().map(function (r) { return String(r[0]); });
    var expected = lines.map(function (l) { return l[0]; });
    var same = expected.every(function (t, i) { return current[i] === t; }) &&
      current.slice(expected.length).every(function (t) { return !t; });
    if (!same) {
      start.clear();
      writeGuide_(start);
    }
  }
}

function title_(sh, a1, text) {
  sh.getRange(a1).setValue(text).setFontSize(18).setFontWeight('bold');
}

function header_(range) {
  range.setFontWeight('bold').setBackground(COLOR.HEADER_BG);
}

function setupHiddenSheet_(ss, sh) {
  sh.hideSheet();
}

function guideLines_() {
  return [
    ['💸 Controle Financeiro Open Finance', 'title'],
    ['Quanto você já gastou no mês, quanto ainda vai sair e quanto sobra do salário, com as faturas do ' +
      'cartão lado a lado e dados importados automaticamente das suas contas e cartões via Open Finance (Pluggy).',
      'muted'],
    ['', ''],
    ['1. Conecte seus bancos no Meu Pluggy (gratuito para uso pessoal)', 'h'],
    ['Abra meu.pluggy.ai, crie sua conta e conecte suas contas e cartões (consentimento do Open Finance).',
      'link', 'https://meu.pluggy.ai'],
    ['2. Crie suas credenciais de desenvolvedor na Pluggy', 'h'],
    ['No Dashboard da Pluggy (dashboard.pluggy.ai), crie uma conta.', 'link', 'https://dashboard.pluggy.ai'],
    ['Em Customization/Personalização → Conectores, adicione o conector "MeuPluggy" ANTES de criar a aplicação.', ''],
    ['Crie uma aplicação (Development) e copie o Client ID e o Client Secret.', ''],
    ['3. Gere os Item IDs (um por banco)', 'h'],
    ['Na aplicação Demo do Dashboard, conecte o "MeuPluggy" e autorize sua conta (OAuth). Isso cria um ' +
      'item por banco. Copie o Item ID de cada um (formato xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx).', ''],
    ['4. Configure esta planilha', 'h'],
    ['Menu 💸 Finanças → Configurar credenciais da Pluggy. Na primeira vez o Google pede autorização: ' +
      'escolha sua conta → "Avançado" → "Acessar … (não seguro)" → Permitir. O script é desta cópia, ' +
      'roda na sua conta Google e só se comunica com api.pluggy.ai.', ''],
    ['Cole o Client ID, o Client Secret e os Item IDs → Testar conexão → Salvar e sincronizar.', ''],
    ['5. Informe seu salário', 'h'],
    ['Na aba Faturas, digite seu salário líquido mensal. Pronto: veja quanto resta no mês atual.', ''],
    ['', ''],
    ['Como funciona', 'h'],
    ['• Gastos do mês = fatura do cartão que vence no mês (parcelas + outras compras já lançadas) + ' +
      'estimativa das compras que ainda vão entrar na fatura + Pix/débitos já feitos na conta + estimativa ' +
      'do que ainda vai sair da conta (média dos últimos 3 meses). Resta no mês = salário − gastos do mês.', ''],
    ['• A aba Faturas mostra a fatura atual e a próxima lado a lado, com os itens de cada uma. Marque ' +
      '"É de outra pessoa?" no que alguém te reembolsa (numa parcela, vale para a compra inteira); marque ' +
      'várias e depois "Aplicar marcações".', ''],
    ['• Pagamento de fatura, Pix para você mesmo e aplicações não contam como gasto (evita dupla contagem).', ''],
    ['• A planilha atualiza sozinha 2x por dia (menu → Ativar atualização automática). O Meu Pluggy ' +
      'atualiza os dados dos bancos 1x por dia.', ''],
    ['', ''],
    ['Privacidade', 'h'],
    ['• Suas credenciais ficam guardadas nas propriedades do script, visíveis só para você ' +
      '(nunca em células). Para apagá-las: menu → Remover minhas credenciais.', ''],
    ['• Quem tiver acesso a esta planilha vê suas transações: não compartilhe sua cópia.', ''],
    ['• O plano gratuito do Meu Pluggy é para uso pessoal: cada pessoa usa as próprias credenciais.', ''],
  ];
}

function writeGuide_(sh) {
  guideLines_().forEach(function (l, i) {
    var cell = sh.getRange(i + 1, 1);
    if (l[1] === 'link') cell.setRichTextValue(linkText_(l[0], l[2]));
    else cell.setValue(l[0]);
    cell.setWrap(true).setVerticalAlignment('middle');
    if (l[1] === 'title') cell.setFontSize(20).setFontWeight('bold');
    else if (l[1] === 'h') cell.setFontSize(13).setFontWeight('bold');
    else if (l[1] === 'muted') cell.setFontColor(COLOR.MUTED);
  });
}

function setupStartSheet_(ss, sh) {
  sh.setColumnWidth(1, 900);
  writeGuide_(sh);
  sh.setHiddenGridlines(true);
}

function setupInvoicesSheet_(ss, sh) {
  sh.setHiddenGridlines(true);
  title_(sh, 'A1', '💳 Mês atual e faturas');
  sh.getRange(FT.STATUS).setFontColor(COLOR.MUTED).setFontStyle('italic');
  sh.getRange(FT.APPLY_LABEL).setValue(FT.APPLY_IDLE).setHorizontalAlignment('right').setFontWeight('bold')
    .setNote('Marque quantas caixas quiser nas listas e depois marque esta para aplicar tudo de uma vez. ' +
      'Mudar o salário também aplica o que estiver pendente.');
  sh.getRange(FT.APPLY).insertCheckboxes().setValue(false);
  sh.setColumnWidth(8, 30);

  // salário e "Resta no mês" (valores escritos pelo script: fórmulas dependeriam da localidade)
  sh.getRange(FT.MONTH_ROW, 1, 3, 1).setValues(FT.MONTH_LABELS).setFontWeight('bold');
  sh.getRange(FT.SALARY).setNumberFormat(CURRENCY_FMT).setBackground('#fff8e1')
    .setNote('Digite seu salário líquido (o que cai na conta).');
  sh.getRange(FT.TOTAL).setNumberFormat(CURRENCY_FMT).setFontWeight('bold');
  sh.getRange(FT.REMAINING).setNumberFormat(CURRENCY_FMT).setFontSize(16).setFontWeight('bold');
  setNamed_(ss, NAMED.SALARY, sh.getRange(FT.SALARY));
  setNamed_(ss, NAMED.TOTAL, sh.getRange(FT.TOTAL));
  setNamed_(ss, NAMED.REMAINING, sh.getRange(FT.REMAINING));
  sh.getRange(FT.MONTH_LINES_ROW, FT.MONTH_LINES_COL + 2, FT.MONTH_LINES_MAX, 1).setNumberFormat(CURRENCY_FMT);

  FT.BLOCKS.forEach(function (c0) {
    [90, 260, 110, 70, 140, 130].forEach(function (w, i) { sh.setColumnWidth(c0 + i, w); });
    sh.getRange(FT.TITLE_ROW, c0).setFontSize(13).setFontWeight('bold');
    sh.getRange(FT.LINES_ROW, c0 + 2, FT.LINES_MAX, 1).setNumberFormat(CURRENCY_FMT);
    sh.getRange(FT.ITEM_TITLE_ROW, c0).setFontWeight('bold');
    header_(sh.getRange(FT.ITEM_ROW - 1, c0, 1, FT.HEADERS.length).setValues([FT.HEADERS]));
    sh.getRange(FT.ITEM_ROW, c0, FT.ITEM_MAX, 1).setNumberFormat(DATE_FMT);
    sh.getRange(FT.ITEM_ROW, c0 + 2, FT.ITEM_MAX, 1).setNumberFormat(CURRENCY_FMT);
    sh.getRange(FT.ITEM_ROW, c0 + 3, FT.ITEM_MAX, 1).setNumberFormat('@');
    sh.hideColumns(c0 + 6);
  });
  var remaining = sh.getRange(FT.REMAINING);
  sh.setConditionalFormatRules([
    SpreadsheetApp.newConditionalFormatRule().whenNumberLessThan(0)
      .setBackground('#fde8e8').setRanges([remaining]).build(),
    SpreadsheetApp.newConditionalFormatRule().whenNumberGreaterThanOrEqualTo(0)
      .setBackground('#e6f4ea').setRanges([remaining]).build(),
  ].concat(FT.BLOCKS.map(function (c0) {
    var col = String.fromCharCode(64 + c0 + 5);  // coluna da caixa (F ou N)
    return SpreadsheetApp.newConditionalFormatRule().whenFormulaSatisfied('=$' + col + FT.ITEM_ROW)
      .setFontColor('#9aa0a6').setStrikethrough(true)
      .setRanges([sh.getRange(FT.ITEM_ROW, c0, FT.ITEM_MAX, 5)]).build();
  })));
  sh.setFrozenRows(3);
}

function setupSummarySheet_(ss, sh) {
  sh.setHiddenGridlines(true);
  [280, 130, 130, 130, 30].forEach(function (w, i) { sh.setColumnWidth(i + 1, w); });
  title_(sh, 'A1', '📊 Onde gastei');
  sh.getRange(SM.STATUS).setFontColor(COLOR.MUTED).setFontStyle('italic');
  sh.getRange('A3').setValue('Mês').setFontWeight('bold');
  sh.getRange('B3').setNumberFormat('@').setBackground('#fff8e1');
  ss.setNamedRange(NAMED.SUMMARY_MONTH, sh.getRange('B3'));
  sh.getRange(SM.KPI_ROW, 1, 3, 1).setValues([['Gasto no mês'], ['Mês anterior'], ['Entradas no mês']])
    .setFontWeight('bold');
  sh.getRange(SM.KPI_ROW, 2, 3, 1).setNumberFormat(CURRENCY_FMT);
  sh.getRange(SM.KPI_ROW, 2).setFontSize(14).setFontWeight('bold');

  var sections = [
    [SM.CAT_TITLE, SM.CAT_ROW, ['Categoria', 'Este mês', 'Mês anterior', 'Variação'], 'Por categoria', SM.CAT_MAX],
    [SM.TOP_TITLE, SM.TOP_ROW, ['Onde', 'Total', 'Vezes'], 'Maiores favorecidos', SM.TOP_MAX],
    [SM.SERIES_TITLE, SM.SERIES_ROW, ['Mês', 'Gastos', 'Entradas'], 'Gastos × entradas — últimos 12 meses', SM.SERIES_N],
    [SM.CHECK_TITLE, SM.CHECK_ROW, ['Fatura', 'Total oficial', 'Soma das transações', 'Diferença'],
      'Conferência das faturas (a diferença costuma ser juros, encargos ou saldo anterior)', SM.CHECK_MAX],
  ];
  sections.forEach(function (s) {
    sh.getRange(s[0], 1).setValue(s[3]).setFontSize(13).setFontWeight('bold');
    header_(sh.getRange(s[1] - 1, 1, 1, s[2].length).setValues([s[2]]));
    sh.getRange(s[1], 1, s[4], 1).setNumberFormat('@');
    sh.getRange(s[1], 2, s[4], 3).setNumberFormat(CURRENCY_FMT);
  });
  sh.getRange(SM.TOP_ROW, 3, SM.TOP_MAX, 1).setNumberFormat('0');
  sh.setFrozenRows(2);
}

function setupTxSheet_(ss, sh) {
  header_(sh.getRange(1, 1, 1, TX_NCOLS).setValues([TX_HEADERS]));
  sh.setFrozenRows(1);
  [90, 320, 110, 170, 150, 170, 80, 80, 70, 60, 220].forEach(function (w, i) { sh.setColumnWidth(i + 1, w); });
  sh.hideColumns(TX_VISIBLE + 1, TX_NCOLS - TX_VISIBLE);
  sh.getRange(1, TX_COL.USER_CATEGORY).setBackground('#fff8e1')
    .setNote('Corrija a categoria aqui (o sync nunca sobrescreve esta coluna). "' + INTERNAL_USER_CATEGORY +
      '" tira a transação dos gastos; "' + THIRD_PARTY_USER_CATEGORY + '" marca o que alguém te reembolsa.');
  sh.getRange(1, 3).setNote('Saída negativa, entrada positiva.');
  sh.getRange(1, 9).setNote('Mês de vencimento da fatura do cartão em que a transação entra.');
  sh.setConditionalFormatRules(txRules_(sh));
  sh.hideSheet();
}
