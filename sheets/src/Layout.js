/**
 * Cria as abas e o layout fixo (títulos, entradas, formatos, intervalos nomeados).
 * Idempotente: só monta o que estiver faltando e conserta layouts de versões
 * anteriores (repairLayout_). Roda no onOpen, então uma cópia nova se monta sozinha.
 */

var NAMED = {
  MONTH: 'PREV_MES',
  SALARY: 'PREV_SALARIO',
  CARD_ESTIMATE: 'PREV_ESTIMAR_CARTAO',
  BANK_OTHER: 'PREV_OUTROS_CONTA',
  TOTAL: 'PREV_TOTAL',
  REMAINING: 'PREV_SOBRA',
  SUMMARY_MONTH: 'RES_MES',
};

// Previsão
var FC = {
  STATUS: 'A2', LINES_ROW: 10, LINES_MAX: 7, ITEM_TITLE_ROW: 19, ITEM_ROW: 21, ITEM_MAX: 400,
  INPUT_LABELS: [['Mês'], ['Salário líquido mensal'], ['Estimar compras futuras no cartão'],
    ['Estimar gastos futuros na conta (Pix, débito)']],
  ITEM_HEADERS: ['Data', 'Descrição', 'Valor', 'Origem', 'Categoria', 'É de outra pessoa?', 'chave'],
  APPLY: 'F19', APPLY_LABEL: 'E19', APPLY_IDLE: 'Aplicar marcações →', APPLY_PENDING: '⏳ Aplicar marcações →',
};
// Faturas: fatura atual (bloco A–G) e próxima (bloco I–O), lado a lado
var FT = {
  STATUS: 'A2', APPLY_LABEL: 'E3', APPLY: 'F3', TITLE_ROW: 5, LINES_ROW: 7, LINES_MAX: 6,
  ITEM_TITLE_ROW: 14, ITEM_ROW: 16, ITEM_MAX: 300, BLOCKS: [1, 9],
  HEADERS: ['Data', 'Descrição', 'Valor', 'Parcela', 'Categoria', 'É de outra pessoa?', 'chave'],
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
  var builders = [
    [SHEET.START, setupStartSheet_],
    [SHEET.FORECAST, setupForecastSheet_],
    [SHEET.INVOICES, setupInvoicesSheet_],
    [SHEET.SUMMARY, setupSummarySheet_],
    [SHEET.TX, setupTxSheet_],
    [SHEET.ACCOUNTS, setupHiddenSheet_],
    [SHEET.BILLS, setupHiddenSheet_],
    [SHEET.LOG, setupHiddenSheet_],
  ];
  if (builders.every(function (b) { return ss.getSheetByName(b[0]); })) {
    repairLayout_(ss);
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
  return created;
}

function linkText_(text, url) {
  return SpreadsheetApp.newRichTextValue().setText(text).setLinkUrl(url).build();
}

/**
 * Previsão: sobra verde/vermelha (comparação numérica) e itens de outras pessoas
 * riscados. Fórmulas sem separador de argumentos: funcionam em qualquer localidade.
 */
function forecastRules_(sh) {
  var cell = sh.getRange('E4');
  return [
    SpreadsheetApp.newConditionalFormatRule().whenNumberLessThan(0)
      .setBackground('#fde8e8').setRanges([cell]).build(),
    SpreadsheetApp.newConditionalFormatRule().whenNumberGreaterThanOrEqualTo(0)
      .setBackground('#e6f4ea').setRanges([cell]).build(),
    SpreadsheetApp.newConditionalFormatRule().whenFormulaSatisfied('=$F' + FC.ITEM_ROW)
      .setFontColor('#9aa0a6').setStrikethrough(true)
      .setRanges([sh.getRange(FC.ITEM_ROW, 1, FC.ITEM_MAX, 5)]).build(),
  ];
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

/** Lista "Gastos do mês" na Previsão (título, cabeçalho, formatos, coluna de chave oculta). */
function setupItemsSection_(sh) {
  sh.getRange(FC.ITEM_TITLE_ROW, 1).setValue('Gastos do mês').setFontSize(13).setFontWeight('bold');
  header_(sh.getRange(FC.ITEM_ROW - 1, 1, 1, FC.ITEM_HEADERS.length).setValues([FC.ITEM_HEADERS]));
  sh.getRange(FC.ITEM_ROW - 1, 6).setNote('Marque o que é de outra pessoa que te reembolsa: sai da previsão e ' +
    'dos gastos. Numa parcela, vale para a compra inteira (todas as parcelas); fica como "De outra pessoa" ' +
    'em Minha categoria, na aba Transações.');
  setupApplyButton_(sh);
  sh.getRange(FC.ITEM_ROW, 1, FC.ITEM_MAX, 1).setNumberFormat(DATE_FMT);
  sh.getRange(FC.ITEM_ROW, 3, FC.ITEM_MAX, 1).setNumberFormat(CURRENCY_FMT);
  sh.getRange(FC.ITEM_ROW, 4, FC.ITEM_MAX, 1).setNumberFormat('@');
  sh.setColumnWidth(6, 150);
  sh.hideColumns(7);
}

/** Caixa "Aplicar marcações": as caixas da lista são marcadas em lote e aplicadas aqui. */
function setupApplyButton_(sh) {
  sh.getRange(FC.APPLY_LABEL).setValue(FC.APPLY_IDLE).setHorizontalAlignment('right').setFontWeight('bold')
    .setNote('Marque quantas caixas quiser na lista e depois marque esta para aplicar tudo de uma vez. ' +
      'Mudar o mês, o salário ou as opções também aplica o que estiver pendente.');
  sh.getRange(FC.APPLY).insertCheckboxes().setValue(false);
}

/**
 * Conserta planilhas montadas por versões anteriores (idempotente e barato):
 * fórmulas que dependiam da localidade, colunas novas, a lista "Gastos do mês",
 * a aba Recorrentes (removida) e o guia desatualizado.
 */
function repairLayout_(ss) {
  var fc = ss.getSheetByName(SHEET.FORECAST);
  if (fc) {
    if (fc.getRange('E4').getFormula()) fc.getRange('E4').clearContent();
    if (!ss.getRangeByName(NAMED.REMAINING)) ss.setNamedRange(NAMED.REMAINING, fc.getRange('E4'));
    fc.getRange('A4:A7').setValues(FC.INPUT_LABELS);
    var header = fc.getRange(FC.ITEM_ROW - 1, 1, 1, FC.ITEM_HEADERS.length).getValues()[0];
    if (header.join('|') !== FC.ITEM_HEADERS.join('|')) {
      // layout antigo: lista de parcelas começava 1 linha acima
      fc.getRange(FC.LINES_ROW, 1, FC.ITEM_ROW + FC.ITEM_MAX - FC.LINES_ROW, 7).clearContent();
      fc.getRange(FC.LINES_ROW, 6, FC.ITEM_ROW + FC.ITEM_MAX - FC.LINES_ROW, 1).removeCheckboxes();
      fc.getRange(FC.LINES_ROW, 1, FC.ITEM_ROW - FC.LINES_ROW, 7).setBackground(null).setFontWeight('normal')
        .setFontSize(10);
      header_(fc.getRange(FC.LINES_ROW - 1, 1, 1, 4));
      fc.getRange(FC.LINES_ROW, 2, FC.LINES_MAX, 1).setNumberFormat(CURRENCY_FMT);
      setupItemsSection_(fc);
    }
    if (fc.getRange(FC.APPLY_LABEL).getValue() === '') setupApplyButton_(fc);
    fc.setConditionalFormatRules(forecastRules_(fc));
  }
  var tx = ss.getSheetByName(SHEET.TX);
  if (tx) {
    if (tx.getRange(1, TX_NCOLS).getValue() !== TX_HEADERS[TX_NCOLS - 1]) {
      header_(tx.getRange(1, 1, 1, TX_NCOLS).setValues([TX_HEADERS]));
      tx.hideColumns(TX_VISIBLE + 1, TX_NCOLS - TX_VISIBLE);
    }
    tx.setConditionalFormatRules(txRules_(tx));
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
    ['Quanto você já gastou no mês, quanto ainda vai sair e quanto sobra do salário — no mês atual e nos ' +
      'próximos —, com dados importados automaticamente das suas contas e cartões via Open Finance (Pluggy).', 'muted'],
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
    ['Na aba Previsão, digite seu salário líquido mensal. Pronto: veja quanto resta no mês atual e a sobra ' +
      'prevista dos próximos meses.', ''],
    ['', ''],
    ['Como funciona', 'h'],
    ['• Previsão de um mês = fatura do cartão que vence nele (parcelas + outras compras já lançadas) + ' +
      'estimativa das compras que ainda vão entrar na fatura + Pix/débitos já feitos na conta + estimativa ' +
      'do que ainda vai sair da conta (média dos últimos 3 meses).', ''],
    ['• "Gastos do mês", na Previsão, lista tudo o que já está lançado no mês escolhido. Marque "É de outra ' +
      'pessoa?" no que alguém te reembolsa: sai da previsão e dos gastos (numa parcela, vale para a compra ' +
      'inteira).', ''],
    ['• A aba Faturas mostra a fatura atual e a próxima lado a lado, com os itens de cada uma e as mesmas caixas ' +
      '(marque várias e depois "Aplicar marcações").', ''],
    ['• Pagamento de fatura, Pix para você mesmo e aplicações não contam como gasto (evita dupla contagem).', ''],
    ['• Em Transações, a coluna "Minha categoria" corrige a categoria e nunca é sobrescrita. ' +
      '"Transferência interna" tira algo dos gastos; "De outra pessoa" marca o que alguém te reembolsa.', ''],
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

function setupForecastSheet_(ss, sh) {
  sh.setHiddenGridlines(true);
  [330, 140, 130, 470, 150].forEach(function (w, i) { sh.setColumnWidth(i + 1, w); });
  title_(sh, 'A1', '💸 Previsão do mês');
  sh.getRange(FC.STATUS).setFontColor(COLOR.MUTED).setFontStyle('italic');

  sh.getRange('A4:A7').setValues(FC.INPUT_LABELS).setFontWeight('bold');
  sh.getRange('B4').setNumberFormat('@').setBackground('#fff8e1');
  sh.getRange('B5').setNumberFormat(CURRENCY_FMT).setBackground('#fff8e1')
    .setNote('Digite seu salário líquido (o que cai na conta).');
  sh.getRange('B6:B7').insertCheckboxes().setValue(true);
  ss.setNamedRange(NAMED.MONTH, sh.getRange('B4'));
  ss.setNamedRange(NAMED.SALARY, sh.getRange('B5'));
  ss.setNamedRange(NAMED.CARD_ESTIMATE, sh.getRange('B6'));
  ss.setNamedRange(NAMED.BANK_OTHER, sh.getRange('B7'));

  sh.getRange('D4:D5').setValues([['Sobra prevista'], ['Gastos previstos']])
    .setHorizontalAlignment('right').setFontWeight('bold');
  // Sobra é escrita pelo script (renderForecast_): fórmulas dependem da localidade
  // da planilha (vírgula × ponto e vírgula) e quebrariam em cópias pt_BR/en_US.
  sh.getRange('E4').setNumberFormat(CURRENCY_FMT).setFontSize(16).setFontWeight('bold');
  sh.getRange('E5').setNumberFormat(CURRENCY_FMT).setFontSize(12).setFontWeight('bold');
  ss.setNamedRange(NAMED.REMAINING, sh.getRange('E4'));
  ss.setNamedRange(NAMED.TOTAL, sh.getRange('E5'));
  sh.setConditionalFormatRules(forecastRules_(sh));

  header_(sh.getRange(FC.LINES_ROW - 1, 1, 1, 4).setValues([['Item', 'Valor', 'Tipo', 'Como foi calculado']]));
  sh.getRange(FC.LINES_ROW, 2, FC.LINES_MAX, 1).setNumberFormat(CURRENCY_FMT);
  sh.getRange(FC.LINES_ROW, 4, FC.LINES_MAX, 1).setWrap(true);

  setupItemsSection_(sh);
  sh.setFrozenRows(2);
}

function setupInvoicesSheet_(ss, sh) {
  sh.setHiddenGridlines(true);
  title_(sh, 'A1', '💳 Faturas do cartão');
  sh.getRange(FT.STATUS).setFontColor(COLOR.MUTED).setFontStyle('italic');
  sh.getRange(FT.APPLY_LABEL).setValue(FC.APPLY_IDLE).setHorizontalAlignment('right').setFontWeight('bold')
    .setNote('Marque quantas caixas quiser nas listas e depois marque esta para aplicar tudo de uma vez.');
  sh.getRange(FT.APPLY).insertCheckboxes().setValue(false);
  sh.setColumnWidth(8, 30);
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
  sh.setConditionalFormatRules(FT.BLOCKS.map(function (c0) {
    var col = String.fromCharCode(64 + c0 + 5);  // coluna da caixa (F ou N)
    return SpreadsheetApp.newConditionalFormatRule().whenFormulaSatisfied('=$' + col + FT.ITEM_ROW)
      .setFontColor('#9aa0a6').setStrikethrough(true)
      .setRanges([sh.getRange(FT.ITEM_ROW, c0, FT.ITEM_MAX, 5)]).build();
  }));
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
}
