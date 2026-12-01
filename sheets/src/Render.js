/**
 * Preenche as abas Previsão e Resumo a partir dos dados salvos.
 * Não acessa a rede: pode rodar no onEdit (gatilho simples).
 */

function loadData_(ss) {
  return { txs: classifyAll(readTransactions_(ss)), bills: readBills_(ss) };
}

function renderAll(ss, data) {
  ss = ss || SpreadsheetApp.getActive();
  ensureSheets(ss);
  // marcações pendentes da lista não se perdem ao redesenhar (sync, Recalcular)
  if (applyThirdPartyMarks_(ss, readListMarks_(ss)).changed) data = null;
  data = data || loadData_(ss);
  var today = todayLocal();
  renderForecast_(ss, data, today);
  renderInvoices_(ss, data, today);
  renderSummary_(ss, data, today);
}

function statusLine_(ss) {
  var log = lastLog_(ss);
  if (!log) return 'Sem dados ainda: menu 💸 Finanças → Configurar credenciais da Pluggy.';
  var tz = ss.getSpreadsheetTimeZone();
  var fmt = function (iso) { return Utilities.formatDate(new Date(iso), tz, 'dd/MM HH:mm'); };
  var text = 'Última sincronização: ' + fmt(log.finishedAt) + ' (' + log.status + ')';
  try {
    var items = JSON.parse(log.items || '{}');
    var upd = Object.keys(items).map(function (k) { return items[k].lastUpdatedAt; }).filter(Boolean).sort();
    if (upd.length) text += ' · dados do Meu Pluggy de ' + fmt(upd[0]);
  } catch (e) { /* log antigo/inválido */ }
  // avisos do último sync ficam visíveis (o sync automático não abre alerta)
  if (log.errors) {
    var warn = String(log.errors);
    text += ' · ⚠ ' + (warn.length > 300 ? warn.slice(0, 299) + '…' : warn);
  }
  return text;
}

function localDateCell_(d) {
  return new Date(Number(d.slice(0, 4)), Number(d.slice(5, 7)) - 1, Number(d.slice(8, 10)));
}

/** Atualiza a lista de um seletor de mês e devolve o mês escolhido ("YYYY-MM"). */
function selectMonth_(cell, months) {
  var labels = months.map(monthLabel);
  if (!labels.length) {
    cell.clearDataValidations().setValue('');
    return null;
  }
  cell.setDataValidation(SpreadsheetApp.newDataValidation().requireValueInList(labels, true)
    .setAllowInvalid(false).build());
  var chosen = parseMonthLabel(cell.getDisplayValue());
  if (!chosen || months.indexOf(chosen) < 0) {
    chosen = months[0];
    cell.setValue(labels[0]);
  }
  return chosen;
}

// ------------------------------------------------------------------ Previsão

function itemOrigin_(t) {
  if (t.accountType !== 'CREDIT') return 'Conta';
  if (t.paymentType === 'INSTALLMENT' && t.installmentNumber) {
    return 'Cartão · parcela ' + t.installmentNumber + '/' + t.totalInstallments;
  }
  return 'Cartão';
}

function renderForecast_(ss, data, today) {
  var sh = sheet_(ss, SHEET.FORECAST);
  sh.getRange(FC.STATUS).setValue(statusLine_(ss));
  var months = [];
  for (var i = 0; i <= 6; i++) months.push(monthAdd(monthOf(today), i));  // mês atual + 6
  var target = selectMonth_(ss.getRangeByName(NAMED.MONTH), months);
  var isCurrent = target === monthOf(today);
  sh.getRange('D4').setValue(isCurrent ? 'Resta no mês' : 'Sobra prevista');

  sh.getRange(FC.LINES_ROW, 1, FC.LINES_MAX, 4).clearContent().setFontWeight('normal');
  sh.getRange(FC.ITEM_ROW, 1, FC.ITEM_MAX, FC.ITEM_HEADERS.length).clearContent();
  sh.getRange(FC.ITEM_ROW, 6, FC.ITEM_MAX, 1).removeCheckboxes();
  var salary = Number(ss.getRangeByName(NAMED.SALARY).getValue()) || 0;
  if (!ss.getRangeByName(NAMED.REMAINING)) repairLayout_(ss);  // planilha de versão antiga
  var remainingCell = ss.getRangeByName(NAMED.REMAINING);
  if (!data.txs.length) {
    ss.getRangeByName(NAMED.TOTAL).setValue(0);
    remainingCell.setValue(salary > 0 ? salary : 'informe o salário');
    sh.getRange(FC.ITEM_TITLE_ROW, 1).setValue('Gastos do mês');
    sh.getRange(FC.LINES_ROW, 1).setValue('Sem transações ainda: menu 💸 Finanças → Configurar credenciais da Pluggy.');
    return null;
  }

  var fc = forecastMonth(data.txs, data.bills, target, today, salary, {
    includeCardEstimate: ss.getRangeByName(NAMED.CARD_ESTIMATE).getValue() !== false,
    includeBankOther: ss.getRangeByName(NAMED.BANK_OTHER).getValue() !== false,
  });
  var rows = fc.lines.map(function (l) {
    return [l.label, l.amount, l.estimate ? 'estimativa' : 'já lançado', l.detail];
  });
  rows.push([(isCurrent ? 'Total do mês (' : 'Total previsto para ') + monthLabel(target) +
    (isCurrent ? ')' : ''), fc.total, '', '']);
  sh.getRange(FC.LINES_ROW, 1, rows.length, 4).setValues(rows);
  sh.getRange(FC.LINES_ROW + rows.length - 1, 1, 1, 2).setFontWeight('bold');
  ss.getRangeByName(NAMED.TOTAL).setValue(fc.total);
  remainingCell.setValue(salary > 0 ? fc.remaining : 'informe o salário');

  var title = 'Gastos de ' + monthLabel(target) + ' já lançados: ' + brl(fc.itemsTotal) + ' (' +
    fc.itemsCount + (fc.itemsCount === 1 ? ' item' : ' itens') + ')';
  if (fc.thirdPartyTotal) title += ' · ' + brl(fc.thirdPartyTotal) + ' de outras pessoas, fora da conta';
  sh.getRange(FC.ITEM_TITLE_ROW, 1).setValue(title);
  sh.getRange(FC.APPLY_LABEL).setValue(FC.APPLY_IDLE);
  sh.getRange(FC.APPLY).setValue(false);
  var items = fc.items.slice(0, FC.ITEM_MAX).map(function (t) {
    return [localDateCell_(t.localDate), t.description, t.value, itemOrigin_(t),
      categoryPt(t.pluggyCategory), t.thirdParty, t.key];
  });
  if (items.length) {
    sh.getRange(FC.ITEM_ROW, 6, items.length, 1).insertCheckboxes();
    sh.getRange(FC.ITEM_ROW, 1, items.length, FC.ITEM_HEADERS.length).setValues(items);
  }
  return fc;
}

// ------------------------------------------------------------------ Faturas

function shortDate_(d) { return d ? d.slice(8, 10) + '/' + d.slice(5, 7) : ''; }

function renderInvoices_(ss, data, today) {
  var sh = ss.getSheetByName(SHEET.INVOICES);
  if (!sh) return;
  sh.getRange(FT.STATUS).setValue(statusLine_(ss));
  sh.getRange(FT.APPLY_LABEL).setValue(FC.APPLY_IDLE);
  sh.getRange(FT.APPLY).setValue(false);
  var cur = monthOf(today);
  [[cur, 'Fatura atual'], [monthAdd(cur, 1), 'Próxima fatura']].forEach(function (b, i) {
    var c0 = FT.BLOCKS[i];
    sh.getRange(FT.LINES_ROW, c0, FT.LINES_MAX, 3).clearContent().setFontWeight('normal');
    sh.getRange(FT.ITEM_ROW, c0, FT.ITEM_MAX, FT.HEADERS.length).clearContent();
    sh.getRange(FT.ITEM_ROW, c0 + 5, FT.ITEM_MAX, 1).removeCheckboxes();
    var bv = billView(data.txs, data.bills, b[0], today);
    sh.getRange(FT.TITLE_ROW, c0).setValue(b[1] + ' — vence em ' + monthLabel(b[0]) +
      (bv.closed ? ' (fechada em ' + shortDate_(bv.closeDate) + ')' :
        bv.closeDate ? ' (aberta, fecha em ' + shortDate_(bv.closeDate) + ')' : ''));
    var lines = [
      ['Parcelas', bv.installmentsTotal],
      ['Outras compras já lançadas', bv.othersTotal],
    ];
    if (!bv.closed) lines.push(['Compras que ainda vão entrar (estimativa)', bv.estimate]);
    lines.push([bv.closed ? 'Total' : 'Total previsto', bv.total]);
    if (bv.officialTotal !== null) lines.push(['Total oficial da fatura (banco)', bv.officialTotal]);
    if (bv.thirdPartyTotal) lines.push(['De outras pessoas (fora do total)', bv.thirdPartyTotal]);
    sh.getRange(FT.LINES_ROW, c0, lines.length, 3).setValues(lines.map(function (l) { return [l[0], '', l[1]]; }));
    var totalRow = FT.LINES_ROW + lines.findIndex(function (l) { return /^Total( previsto)?$/.test(l[0]); });
    sh.getRange(totalRow, c0, 1, 3).setFontWeight('bold');
    sh.getRange(FT.ITEM_TITLE_ROW, c0).setValue('Itens: ' + brl(bv.itemsTotal) + ' (' + bv.itemsCount +
      (bv.itemsCount === 1 ? ' item' : ' itens') + ')' +
      (bv.thirdPartyTotal ? ' · ' + brl(bv.thirdPartyTotal) + ' de outras pessoas' : ''));
    var items = bv.items.slice(0, FT.ITEM_MAX).map(function (t) {
      return [localDateCell_(t.localDate), t.description, t.value,
        t.installmentNumber ? t.installmentNumber + '/' + t.totalInstallments : '',
        categoryPt(t.pluggyCategory), t.thirdParty, t.key];
    });
    if (items.length) {
      sh.getRange(FT.ITEM_ROW, c0 + 5, items.length, 1).insertCheckboxes();
      sh.getRange(FT.ITEM_ROW, c0, items.length, FT.HEADERS.length).setValues(items);
    }
  });
}

// ------------------------------------------------------------------ Resumo

function renderSummary_(ss, data, today) {
  var sh = sheet_(ss, SHEET.SUMMARY);
  sh.getRange(SM.STATUS).setValue(statusLine_(ss));
  var month = selectMonth_(ss.getRangeByName(NAMED.SUMMARY_MONTH), availableMonths(data.txs, today));
  [[SM.CAT_ROW, SM.CAT_MAX, 4], [SM.TOP_ROW, SM.TOP_MAX, 3], [SM.SERIES_ROW, SM.SERIES_N, 3],
    [SM.CHECK_ROW, SM.CHECK_MAX, 4]].forEach(function (s) {
    sh.getRange(s[0], 1, s[1], s[2]).clearContent();
  });
  sh.getRange(SM.KPI_ROW, 2, 3, 1).clearContent();
  sh.getCharts().forEach(function (c) { sh.removeChart(c); });
  if (!month) return;

  var cats = byCategory(data.txs, month, today).slice(0, SM.CAT_MAX);
  var income = sum(data.txs.filter(function (t) { return t.kind === 'income' && t.month === month; }),
    function (t) { return t.amount; });
  sh.getRange(SM.KPI_ROW, 2, 3, 1).setValues([
    [round2(sum(cats, function (r) { return r.current; }))],
    [round2(sum(cats, function (r) { return r.previous; }))],
    [round2(income)],
  ]);
  if (cats.length) {
    sh.getRange(SM.CAT_ROW, 1, cats.length, 4).setValues(cats.map(function (r) {
      return [r.category, r.current, r.previous, r.change];
    }));
  }
  var top = topCounterparties(data.txs, month, today, SM.TOP_MAX);
  if (top.length) {
    sh.getRange(SM.TOP_ROW, 1, top.length, 3).setValues(top.map(function (r) {
      return [r.counterparty, r.total, r.count];
    }));
  }
  var series = monthlySeries(data.txs, today, SM.SERIES_N);
  sh.getRange(SM.SERIES_ROW, 1, series.length, 3).setValues(series.map(function (r) {
    return [monthLabel(r.month), r.spent, r.income];
  }));
  var check = billCheck(data.txs, data.bills).slice(0, SM.CHECK_MAX);
  var cards = {};
  data.bills.forEach(function (b) { cards[b.accountId] = true; });
  var multiCard = Object.keys(cards).length > 1;
  var accounts = {};
  readAccounts_(ss).forEach(function (a) { accounts[a.id] = a; });
  if (check.length) {
    sh.getRange(SM.CHECK_ROW, 1, check.length, 4).setValues(check.map(function (r) {
      var label = monthLabel(r.billMonth);
      if (multiCard) label += ' · ' + ((accounts[r.accountId] || {}).name || r.accountId.slice(0, 6));
      return [label, r.total, r.transactions, r.difference];
    }));
  }

  // gráficos (refeitos a cada render: o tamanho das tabelas muda)
  var positives = cats.filter(function (r) { return r.current > 0; }).length;
  if (positives) {
    sh.insertChart(sh.newChart().setChartType(Charts.ChartType.BAR)
      .addRange(sh.getRange(SM.CAT_ROW - 1, 1, positives + 1, 2))
      .setNumHeaders(1)
      .setPosition(SM.CAT_TITLE, 6, 0, 0)
      .setOption('title', 'Gasto por categoria — ' + monthLabel(month))
      .setOption('legend', { position: 'none' })
      .setOption('colors', [COLOR.BLUE])
      .setOption('width', 640)
      .setOption('height', Math.max(260, 26 * positives + 90))
      .setOption('hAxis', { format: '"R$" #,##0', gridlines: { color: '#eeeeee' } })
      .build());
  }
  sh.insertChart(sh.newChart().setChartType(Charts.ChartType.LINE)
    .addRange(sh.getRange(SM.SERIES_ROW - 1, 1, SM.SERIES_N + 1, 3))
    .setNumHeaders(1)
    .setPosition(SM.SERIES_TITLE, 6, 0, 0)
    .setOption('title', 'Gastos × entradas — últimos 12 meses')
    .setOption('legend', { position: 'top' })
    .setOption('colors', [COLOR.BLUE, COLOR.ORANGE])
    .setOption('lineWidth', 2)
    .setOption('pointSize', 6)
    .setOption('width', 640)
    .setOption('height', 300)
    .setOption('vAxis', { format: '"R$" #,##0', gridlines: { color: '#eeeeee' } })
    .build());
}
