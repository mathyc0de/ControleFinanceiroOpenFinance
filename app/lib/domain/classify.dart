/// Classificação: gasto × entrada × movimentação interna × "Não contar".
///
/// Convenções:
/// - `spend` > 0 é dinheiro saindo (gasto); estorno no cartão entra como `spend` negativo.
/// - Na conta corrente a Pluggy manda débito negativo; no cartão, compra positiva.
/// - Movimentação interna (pagamento de fatura, Pix para si mesmo, aplicação) não é
///   gasto: contá-la duplicaria a fatura do cartão.
/// - "Não contar" (marcação do usuário, por `itemKey`) tira o gasto de todos os cálculos,
///   mas o item continua nas listas.
library;

import 'categories.dart';
import 'dates.dart';
import 'models.dart';

enum TxKind { expense, income, internal, ignored }

final RegExp _installmentSuffix = RegExp(r'\s*\d{1,2}/\d{1,2}\s*$');

/// "Loja X 2/10" -> "Loja X"
String baseDescription(String? desc) => (desc ?? '').replaceAll(_installmentSuffix, '').trim();

/// Identifica a compra parcelada (igual em todas as parcelas dela). Não usa o valor:
/// a primeira parcela costuma ter centavos de arredondamento diferentes.
String purchaseKey(Tx t) {
  if (!t.isInstallment) return '';
  final base = baseDescription(t.description).toLowerCase();
  final total = t.totalInstallments?.toString() ?? '';
  if (t.purchaseDate.isNotEmpty) {
    final pd = t.purchaseDate.length >= 10 ? t.purchaseDate.substring(0, 10) : t.purchaseDate;
    return [t.accountId, pd, total, base].join('|');
  }
  return [t.accountId, base, total, t.amount.abs().round()].join('|');
}

/// Chave de um item nas listas e nas marcações: a compra parcelada inteira ou a transação.
String itemKey(Tx t) {
  final k = purchaseKey(t);
  return k.isNotEmpty ? k : 'id:${t.id}';
}

/// Crédito no cartão que é o pagamento da fatura, não um estorno. Alguns bancos mandam
/// "PAGAMENTO ON LINE" com uma categoria qualquer (ex.: "Shopping"); contá-lo como
/// estorno abateria a fatura seguinte inteira.
bool isCardBillPayment(String desc) => desc.trimLeft().toLowerCase().startsWith('pagamento');

class ClassifiedTx {
  ClassifiedTx(
    this.tx, {
    required this.kind,
    required this.spend,
    required this.category,
    required this.localDate,
    required this.counterparty,
  });

  final Tx tx;
  final TxKind kind;

  /// Gasto efetivo (0 para entradas, internas e "Não contar").
  final double spend;

  /// Categoria da Pluggy (em inglês, como veio).
  final String category;
  final String localDate;
  final String counterparty;

  String get categoryPt => categoryPtOf(category);
  String get month => localDate.substring(0, 7);
  String get id => tx.id;
  String get accountId => tx.accountId;
  String get accountType => tx.accountType;
  String get dateIso => tx.dateIso;
  String get description => tx.description;
  String get billMonth => tx.billMonth;
  String get paymentType => tx.paymentType;
  String get status => tx.status;
  double get amount => tx.amount;
  bool get isCard => tx.isCard;
  bool get isInstallment => tx.isInstallment;
  bool get isIgnored => kind == TxKind.ignored;

  /// Aparece nas listas de gastos (inclusive os "Não contar", riscados).
  bool get isListed => kind == TxKind.expense || kind == TxKind.ignored;

  /// Valor de saída positivo: compra no cartão ou débito na conta.
  double get value => isCard ? amount : -amount;

  String get key => itemKey(tx);
}

/// Alias para não confundir com o getter `categoryPt`.
String categoryPtOf(String? category) => categoryPt(category);

ClassifiedTx classifyTx(Tx r, {Set<String> ignoredKeys = const {}}) {
  final desc = r.description;
  final category = r.pluggyCategory;
  final internal =
      internalCategories.contains(category) ||
      internalPrefixes.any(desc.startsWith) ||
      (r.isCard && r.amount < 0 && isCardBillPayment(desc));
  var kind = TxKind.income;
  var spend = 0.0;
  if (r.isCard) {
    spend = r.amount; // compra (+) e estorno (−)
    kind = TxKind.expense;
  } else if (r.amount < 0) {
    spend = -r.amount; // débito na conta
    kind = TxKind.expense;
  }
  if (internal) {
    kind = TxKind.internal;
    spend = 0;
  }
  if (kind == TxKind.expense && ignoredKeys.isNotEmpty && ignoredKeys.contains(itemKey(r))) {
    kind = TxKind.ignored;
    spend = 0;
  }
  final cp = r.counterparty.trim();
  return ClassifiedTx(
    r,
    kind: kind,
    spend: spend,
    category: category,
    localDate: localDateOf(r.dateIso),
    counterparty: cp.isNotEmpty ? cp : desc.trim(),
  );
}

List<ClassifiedTx> classifyAll(Iterable<Tx> rows, {Set<String> ignoredKeys = const {}}) => [
  for (final r in rows) classifyTx(r, ignoredKeys: ignoredKeys),
];
