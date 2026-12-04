// Simulador mínimo dos serviços do Apps Script para rodar o código de sheets/src em Node.
// Só implementa os métodos que o projeto usa; chamar um método fora da lista é erro
// (pega nome de método errado antes de ir para o Google).
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const SRC = path.join(__dirname, '..', 'src');
let LOCALE = 'en_US';

/** Em pt_BR o separador de argumentos é ';': uma fórmula com ',' vira #ERROR! no Google. */
function checkFormula(v) {
  if (typeof v !== 'string' || !v.startsWith('=')) return;
  const outsideQuotes = v.replace(/"[^"]*"/g, '');
  if (LOCALE === 'pt_BR' && outsideQuotes.includes(',')) {
    throw new Error('Fórmula com vírgula numa planilha pt_BR vira #ERROR!: ' + v);
  }
}

function colToNum(col) {
  return col.split('').reduce((n, ch) => n * 26 + ch.charCodeAt(0) - 64, 0);
}

function parseA1(a1) {
  const m = /^([A-Z]+)(\d+)?(?::([A-Z]+)(\d+)?)?$/.exec(a1);
  if (!m) throw new Error('A1 inválido: ' + a1);
  const c1 = colToNum(m[1]);
  const r1 = m[2] ? Number(m[2]) : 1;
  const c2 = m[3] ? colToNum(m[3]) : c1;
  const r2 = m[4] ? Number(m[4]) : (m[3] ? null : r1);
  return { row: r1, col: c1, numRows: r2 === null ? null : r2 - r1 + 1, numCols: c2 - c1 + 1 };
}

/** Builder encadeável que aceita só os métodos listados. */
function builder(name, allowed, onBuild) {
  const state = { calls: [] };
  const obj = {};
  allowed.forEach((m) => {
    obj[m] = (...args) => { state.calls.push([m, args]); return obj; };
  });
  obj.build = () => (onBuild ? onBuild(state) : { kind: name, calls: state.calls });
  return obj;
}

const FORMAT_METHODS = ['setNumberFormat', 'setFontSize', 'setFontWeight', 'setFontColor', 'setFontStyle',
  'setBackground', 'setNote', 'setWrap', 'setVerticalAlignment', 'setHorizontalAlignment'];

class Range {
  constructor(sheet, row, col, numRows, numCols) {
    if (row < 1 || col < 1 || numRows < 1 || numCols < 1) {
      throw new Error(`Range inválido (${row},${col},${numRows},${numCols})`);
    }
    if (row + numRows - 1 > sheet.maxRows) {
      throw new Error('The coordinates of the range are outside the dimensions of the sheet.');
    }
    Object.assign(this, { sheet, row, col, numRows, numCols });
    FORMAT_METHODS.forEach((m) => { this[m] = () => this; });
  }
  cells(fn) {
    for (let r = 0; r < this.numRows; r++) for (let c = 0; c < this.numCols; c++) fn(this.row + r, this.col + c, r, c);
  }
  getValues() {
    const out = Array.from({ length: this.numRows }, () => new Array(this.numCols).fill(''));
    this.cells((R, C, r, c) => { out[r][c] = this.sheet.get(R, C); });
    return out;
  }
  setValues(values) {
    values.forEach((row) => row.forEach(checkFormula));
    if (values.length !== this.numRows || values.some((row) => row.length !== this.numCols)) {
      throw new Error(`setValues: dimensões ${values.length}x${values[0] && values[0].length} ≠ ` +
        `${this.numRows}x${this.numCols}`);
    }
    this.cells((R, C, r, c) => this.sheet.set(R, C, values[r][c]));
    return this;
  }
  getValue() { return this.sheet.get(this.row, this.col); }
  getDisplayValue() { const v = this.getValue(); return v instanceof Date ? v.toISOString() : String(v); }
  setValue(v) { checkFormula(v); this.cells((R, C) => this.sheet.set(R, C, v)); return this; }
  setFormula(f) { return this.setValue(f); }
  getFormula() { const v = this.getValue(); return typeof v === 'string' && v.startsWith('=') ? v : ''; }
  getFormulas() { return this.getValues().map((r) => r.map((v) => (typeof v === 'string' && v.startsWith('=') ? v : ''))); }
  setRichTextValue(rt) {
    if (!rt || rt.kind !== 'richText') throw new Error('setRichTextValue espera um RichTextValue');
    this.cells((R, C) => { this.sheet.set(R, C, rt.text); this.sheet.links.set(R + ':' + C, rt.url); });
    return this;
  }
  clearContent() { this.cells((R, C) => this.sheet.set(R, C, '')); return this; }
  insertCheckboxes() { this.cells((R, C) => { this.sheet.checkboxes.add(R + ':' + C); this.sheet.set(R, C, false); }); return this; }
  removeCheckboxes() { this.cells((R, C) => this.sheet.checkboxes.delete(R + ':' + C)); return this; }
  setDataValidation(rule) { this.sheet.validations.push([this.getA1Notation(), rule]); return this; }
  clearDataValidations() { return this; }
  createFilter() {
    if (this.sheet.filter) throw new Error('You can\'t create a filter in a sheet that already has a filter.');
    this.sheet.filter = { range: this, remove: () => { this.sheet.filter = null; } };
    return this.sheet.filter;
  }
  getSheet() { return this.sheet; }
  getRow() { return this.row; }
  getColumn() { return this.col; }
  getLastRow() { return this.row + this.numRows - 1; }
  getLastColumn() { return this.col + this.numCols - 1; }
  getNumRows() { return this.numRows; }
  getA1Notation() { return `R${this.row}C${this.col}:${this.numRows}x${this.numCols}`; }
}

class Sheet {
  constructor(ss, name, id) {
    Object.assign(this, { ss, name, id, data: new Map(), maxRows: 1000, maxCols: 26, hidden: false,
      filter: null, charts: [], checkboxes: new Set(), validations: [], cfRules: [], frozen: 0, links: new Map() });
  }
  get(r, c) { const v = this.data.get(r + ':' + c); return v === undefined ? '' : v; }
  set(r, c, v) { if (v === '' || v === null || v === undefined) this.data.delete(r + ':' + c); else this.data.set(r + ':' + c, v); }
  getName() { return this.name; }
  getSheetId() { return this.id; }
  getRange(a, b, c, d) {
    if (typeof a === 'string') {
      const p = parseA1(a);
      return new Range(this, p.row, p.col, p.numRows === null ? this.maxRows - p.row + 1 : p.numRows, p.numCols);
    }
    return new Range(this, a, b, c === undefined ? 1 : c, d === undefined ? 1 : d);
  }
  getRangeList(list) {
    const ranges = list.map((a1) => this.getRange(a1));
    return { setNumberFormat: () => ({ ranges }) };
  }
  getLastRow() { let m = 0; for (const k of this.data.keys()) m = Math.max(m, Number(k.split(':')[0])); return m; }
  getMaxRows() { return this.maxRows; }
  insertRowsAfter(after, n) { this.maxRows += n; return this; }
  setColumnWidth() { return this; }
  hideColumns() { return this; }
  setFrozenRows(n) { this.frozen = n; return this; }
  setHiddenGridlines() { return this; }
  getConditionalFormatRules() { return this.cfRules.slice(); }
  setConditionalFormatRules(rules) { this.cfRules = rules; return this; }
  getFilter() { return this.filter; }
  clearContents() { this.data.clear(); return this; }
  clear() { this.data.clear(); this.links.clear(); return this; }
  appendRow(row) { const r = this.getLastRow() + 1; row.forEach((v, i) => this.set(r, i + 1, v)); return this; }
  deleteRows(start, n) {
    const moved = new Map();
    for (const [k, v] of this.data) {
      const [r, c] = k.split(':').map(Number);
      if (r < start) moved.set(k, v);
      else if (r >= start + n) moved.set((r - n) + ':' + c, v);
    }
    this.data = moved;
  }
  hideSheet() { this.hidden = true; return this; }
  isSheetHidden() { return this.hidden; }
  setName(n) {
    if (this.ss.getSheetByName(n)) throw new Error('Já existe uma aba ' + n);
    this.name = n;
    return this;
  }
  getCharts() { return this.charts.slice(); }
  removeChart(c) { this.charts = this.charts.filter((x) => x !== c); }
  insertChart(c) { this.charts.push(c); }
  newChart() {
    return builder('chart', ['setChartType', 'addRange', 'setNumHeaders', 'setPosition', 'setOption']);
  }
  // utilitário do teste
  dump(a1) { return this.getRange(a1).getValues(); }
}

class Spreadsheet {
  constructor() {
    this.sheets = [];
    this.named = {};
    this.toasts = [];
    this.nextId = 1;
    this.insertSheet('Sheet1');
  }
  getSheetByName(n) { return this.sheets.find((s) => s.name === n) || null; }
  getSheets() { return this.sheets.slice(); }
  insertSheet(name, index) {
    if (this.getSheetByName(name)) throw new Error('Já existe uma aba ' + name);
    const sh = new Sheet(this, name, this.nextId++);
    this.sheets.splice(index === undefined ? this.sheets.length : index, 0, sh);
    return sh;
  }
  deleteSheet(sh) {
    if (!this.sheets.includes(sh)) throw new Error('Aba já apagada');
    this.sheets = this.sheets.filter((s) => s !== sh);
  }
  setNamedRange(n, r) { this.named[n] = r; }
  removeNamedRange(n) {
    if (!(n in this.named)) throw new Error('Intervalo nomeado inexistente: ' + n);
    delete this.named[n];
  }
  // como no Google: o nome de uma aba apagada deixa de apontar para algum lugar
  getRangeByName(n) {
    const r = this.named[n];
    return r && this.sheets.includes(r.sheet) ? r : null;
  }
  setSpreadsheetLocale(l) { LOCALE = l; this.locale = l; }
  setSpreadsheetTimeZone(tz) { this.tz = tz; }
  getSpreadsheetTimeZone() { return this.tz || 'America/Sao_Paulo'; }
  toast(msg) { this.toasts.push(msg); }
  setActiveSheet(sh) { this.active = sh; return sh; }
}

/** Pluggy falsa: dataset = { items: {id: item}, accounts: {itemId: [acc]}, txs: {accId: [tx]}, bills: {accId: [bill]} } */
function fakePluggy(dataset, opts = {}) {
  const calls = [];
  const pageSize = opts.pageSize || 2;
  const json = (code, body) => ({ getResponseCode: () => code, getContentText: () => JSON.stringify(body) });
  return {
    calls,
    fetch(url, params = {}) {
      const u = new URL(url);
      calls.push(u.pathname + u.search);
      if (u.hostname !== 'api.pluggy.ai') throw new Error('host inesperado ' + u.hostname);
      if (u.pathname === '/auth') {
        const body = JSON.parse(params.payload);
        if (body.clientId !== dataset.clientId || body.clientSecret !== dataset.clientSecret) return json(401, { message: 'unauthorized' });
        return json(200, { apiKey: 'k' });
      }
      if (params.headers['X-API-KEY'] !== 'k') return json(403, { message: 'no key' });
      let m;
      if ((m = /^\/items\/(.+)$/.exec(u.pathname))) {
        const item = dataset.items[decodeURIComponent(m[1])];
        return item ? json(200, item) : json(404, { message: 'Item not found' });
      }
      if (u.pathname === '/accounts') return json(200, { results: dataset.accounts[u.searchParams.get('itemId')] || [] });
      if (u.pathname === '/bills') return json(200, { results: dataset.bills[u.searchParams.get('accountId')] || [] });
      if (u.pathname === '/v2/transactions') {
        const acc = u.searchParams.get('accountId');
        if ((dataset.failTxs || {})[acc]) return json(400, { message: 'falha simulada' });
        const all = dataset.txs[acc] || [];
        const start = Number(u.searchParams.get('after') || 0);
        const page = all.slice(start, start + pageSize);
        const next = start + pageSize < all.length ? `?accountId=${acc}&after=${start + pageSize}` : null;
        return json(200, { results: page, next });
      }
      return json(404, { message: 'not found' });
    },
  };
}

function loadProject({ dataset, now, pageSize }) {
  LOCALE = 'en_US';
  const ss = new Spreadsheet();
  const userProps = new Map();
  const triggers = [];
  const alerts = [];
  const pluggy = fakePluggy(dataset, { pageSize });
  const FIXED = new Date(now).getTime();
  class FakeDate extends Date {
    constructor(...a) { if (a.length) super(...a); else super(FIXED); }
    static now() { return FIXED; }
  }
  const ui = {
    createMenu: () => { const m = { addItem: () => m, addSeparator: () => m, addToUi: () => m }; return m; },
    alert: (...a) => { alerts.push(a); return 'YES'; },
    showModalDialog: () => {},
    ButtonSet: { OK: 'OK', YES_NO: 'YES_NO' },
    Button: { YES: 'YES', NO: 'NO' },
  };
  const ctx = {
    console, JSON, Math, Object, Array, String, Number, Boolean, RegExp, Error, Date: FakeDate,
    SpreadsheetApp: {
      getActive: () => ss, getActiveSpreadsheet: () => ss, getUi: () => ui, flush: () => {},
      newDataValidation: () => builder('validation', ['requireValueInList', 'setAllowInvalid', 'setHelpText']),
      newConditionalFormatRule: () => {
        const b = builder('cf', ['whenFormulaSatisfied', 'whenNumberLessThan', 'whenNumberGreaterThanOrEqualTo',
          'setBackground', 'setFontColor', 'setItalic', 'setStrikethrough', 'setRanges']);
        const orig = b.whenFormulaSatisfied;
        b.whenFormulaSatisfied = (f) => { checkFormula(f); return orig(f); };
        return b;
      },
      newRichTextValue: () => {
        const rt = { kind: 'richText', text: '', url: null };
        const b = { setText: (t) => { rt.text = t; return b; }, setLinkUrl: (u) => { rt.url = u; return b; },
          build: () => rt };
        return b;
      },
    },
    Charts: { ChartType: { BAR: 'BAR', LINE: 'LINE' } },
    UrlFetchApp: { fetch: (u, p) => pluggy.fetch(u, p) },
    Utilities: {
      sleep: () => {},
      formatDate: (d, tz, fmt) => new Date(d.getTime() - 3 * 3600e3).toISOString().slice(0, 16),
    },
    PropertiesService: {
      getUserProperties: () => ({
        getProperty: (k) => (userProps.has(k) ? userProps.get(k) : null),
        setProperties: (o) => Object.entries(o).forEach(([k, v]) => userProps.set(k, String(v))),
        deleteProperty: (k) => userProps.delete(k),
      }),
    },
    LockService: { getDocumentLock: () => ({ tryLock: () => true, releaseLock: () => {} }) },
    ScriptApp: {
      newTrigger: (h) => {
        const t = { handler: h };
        const b = { timeBased: () => b, everyHours: (n) => { t.hours = n; return b; },
          create: () => { triggers.push({ getHandlerFunction: () => h, t }); return t; } };
        return b;
      },
      getProjectTriggers: () => triggers.slice(),
      deleteTrigger: (t) => triggers.splice(triggers.indexOf(t), 1),
    },
    HtmlService: { createHtmlOutputFromFile: () => { const h = { setWidth: () => h, setHeight: () => h }; return h; } },
  };
  vm.createContext(ctx);
  fs.readdirSync(SRC).filter((f) => f.endsWith('.js')).sort().forEach((f) => {
    vm.runInContext(fs.readFileSync(path.join(SRC, f), 'utf8'), ctx, { filename: f });
  });
  return { ctx, ss, userProps, triggers, alerts, pluggy };
}

/** Simula uma edição do usuário (o Sheets chama onEdit só para edições humanas). */
function userEdit(env, sheetName, a1, value) {
  const range = env.ss.getSheetByName(sheetName).getRange(a1);
  range.setValue(value);
  env.ctx.onEdit({ range, source: env.ss, value });
}

module.exports = { loadProject, userEdit };
