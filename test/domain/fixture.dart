// Dados sintéticos (nada de dados reais: o repositório é público).
import 'package:controle_financeiro/domain/domain.dart';

const today = '2026-11-20';

Tx tx(
  String id,
  String accountType,
  String dateIso,
  double amount, {
  String? accountId,
  String desc = 'Compra',
  String status = 'POSTED',
  String category = 'Groceries',
  String paymentType = '',
  String billMonth = '',
  int? inst,
  int? total,
  String pd = '',
  String? counterparty,
}) => Tx(
  id: id,
  accountId: accountId ?? (accountType == accountTypeCredit ? 'card' : 'bank'),
  accountType: accountType,
  dateIso: dateIso,
  description: desc,
  amount: amount,
  status: status,
  pluggyCategory: category,
  paymentType: paymentType,
  billMonth: billMonth,
  installmentNumber: inst,
  totalInstallments: total,
  purchaseDate: pd,
  counterparty: counterparty ?? desc,
);

String _m(int m) => m.toString().padLeft(2, '0');

/// Cartão que fecha dia 1 e vence dia 8 do mesmo mês.
final List<Bill> bills = [
  for (final m in [8, 9, 10, 11])
    Bill(id: 'b$m', accountId: 'card', dueDate: '2026-${_m(m)}-08', closingDate: '2026-${_m(m)}-01', totalAmount: 1000),
];

List<Tx> fixtureRows() {
  final rows = <Tx>[];
  for (final (i, m) in [9, 10, 11].indexed) {
    rows.add(
      tx('s$i', 'CREDIT', '2026-${_m(m - 1)}-15T12:00:00Z', 900, paymentType: 'SINGLE', billMonth: '2026-${_m(m)}'),
    );
  }
  rows.addAll([
    tx('d1', 'CREDIT', '2026-11-10T12:00:00Z', 300, paymentType: 'SINGLE', billMonth: '2026-12'),
    tx(
      'd2',
      'CREDIT',
      '2026-12-13T03:00:00Z',
      100,
      desc: 'TV 2/10',
      category: 'Electronics',
      paymentType: 'INSTALLMENT',
      billMonth: '2026-12',
      inst: 2,
      total: 10,
      status: 'PENDING',
      pd: '2026-10-13T20:00:00Z',
    ),
    tx(
      'd3',
      'CREDIT',
      '2026-11-12T12:00:00Z',
      -50,
      desc: 'Estorno de compra',
      category: 'Shopping',
      paymentType: 'SINGLE',
      billMonth: '2026-12',
    ),
    tx(
      'd4',
      'CREDIT',
      '2026-11-08T12:00:00Z',
      -1000,
      desc: 'Pagamento recebido',
      category: 'Credit card payment',
      paymentType: 'SINGLE',
      billMonth: '2026-12',
    ),
    tx(
      'j1',
      'CREDIT',
      '2027-01-13T03:00:00Z',
      100,
      desc: 'TV 3/10',
      category: 'Electronics',
      paymentType: 'INSTALLMENT',
      billMonth: '2027-01',
      inst: 3,
      total: 10,
      status: 'PENDING',
      pd: '2026-10-13T20:00:00Z',
    ),
  ]);
  for (final (i, m) in [8, 9, 10, 11].indexed) {
    rows
      ..add(
        tx(
          'r$i',
          'BANK',
          '2026-${_m(m)}-05T12:00:00Z',
          -1500,
          desc: 'Transferência enviada pelo Pix|Imobiliaria',
          category: 'Transfers',
          counterparty: 'Imobiliaria',
        ),
      )
      ..add(tx('f$i', 'BANK', '2026-${_m(m)}-08T12:00:00Z', -1000, desc: 'Pagamento de fatura', category: 'Transfers'))
      ..add(
        tx(
          'i$i',
          'BANK',
          '2026-${_m(m)}-02T12:00:00Z',
          5000,
          desc: 'Transferência Recebida|Empresa',
          category: 'Salary',
        ),
      );
  }
  rows
    ..add(
      tx(
        'p1',
        'BANK',
        '2026-10-20T12:00:00Z',
        -200,
        desc: 'Transferência enviada pelo Pix|Eu Mesmo',
        category: 'Same person transfer',
      ),
    )
    ..add(
      tx(
        'o1',
        'BANK',
        '2026-10-21T12:00:00Z',
        -90,
        desc: 'Compra no débito|Padaria',
        category: 'Eating out',
        counterparty: 'Padaria',
      ),
    );
  return rows;
}

List<ClassifiedTx> fixture({Set<String> ignoredKeys = const {}}) =>
    classifyAll(fixtureRows(), ignoredKeys: ignoredKeys);

Map<String, ClassifiedTx> byId(List<ClassifiedTx> txs) => {for (final t in txs) t.id: t};

Tx rowById(String id) => fixtureRows().firstWhere((t) => t.id == id);

Map<String, double> linesOf(MonthForecast fc) => {for (final l in fc.lines) l.label: l.amount};
