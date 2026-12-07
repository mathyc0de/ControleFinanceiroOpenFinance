/// Classificação: gasto × entrada × movimentação interna × "Não contar".
///
/// Convenções:
/// - `spend` > 0 é dinheiro saindo (gasto); estorno no cartão entra como `spend` negativo.
/// - Na conta corrente a Pluggy manda débito negativo; no cartão, compra positiva.
/// - Movimentação interna (pagamento de fatura, Pix para si mesmo, aplicação) não é
///   gasto: contá-la duplicaria a fatura do cartão.
/// - "Não contar" (marcação do usuário, por `itemKey`, ver `IgnoredMarks`) tira o gasto de todos os cálculos,
///   mas o item continua nas listas.
library;

import 'dart:math' as math;

import 'categories.dart';
import 'dates.dart';
import 'models.dart';

enum TxKind { expense, income, internal, ignored }

final RegExp _installmentSuffix = RegExp(r'\s*\d{1,2}/\d{1,2}\s*$');

/// "Loja X 2/10" -> "Loja X"
String baseDescription(String? desc) => (desc ?? '').replaceAll(_installmentSuffix, '').trim();

/// Fatura da 1ª parcela ('YYYY-MM'): a da parcela n menos n − 1 meses. É igual em todas
/// as parcelas da compra, mesmo quando o banco muda a data da compra entre elas. Sem a
/// fatura ou o número, a data da compra.
String _firstBill(Tx t) {
  final n = t.installmentNumber;
  if (t.billMonth.length >= 7 && n != null && n >= 1) return monthAdd(t.billMonth.substring(0, 7), -(n - 1));
  return t.purchaseDate.length >= 10 ? t.purchaseDate.substring(0, 10) : t.purchaseDate;
}

const String _purchasePrefix = 'parcela|';

/// Identifica a compra parcelada: cartão + total de parcelas + fatura da 1ª parcela +
/// valor da parcela (em centavos) + descrição sem o "n/N". Não usa a data da compra (há
/// banco que a muda entre as parcelas). O valor separa compras diferentes na mesma loja e
/// no mesmo ciclo; como a 1ª parcela pode ter centavos ou juros a mais, as marcações
/// casam com tolerância (ver `IgnoredMarks`), e não pela chave exata.
String purchaseKey(Tx t) {
  if (!t.isInstallment) return '';
  final cents = (t.amount.abs() * 100).round();
  return '$_purchasePrefix${_purchaseGroup(t)}|$cents|${baseDescription(t.description).toLowerCase()}';
}

String _purchaseGroup(Tx t) => [t.accountId, t.totalInstallments ?? '', _firstBill(t)].join('|');

/// Chave de um item nas listas e nas marcações: a compra parcelada inteira ou a transação.
String itemKey(Tx t) {
  final k = purchaseKey(t);
  return k.isNotEmpty ? k : 'id:${t.id}';
}

/// Mesmo valor de parcela, com folga para os centavos e os juros da 1ª: até R$ 1 ou 5%.
bool _sameInstallmentValue(int a, int b) => (a - b).abs() <= math.max(100, (math.max(a, b) * 0.05).round());

/// Marcações "Não contar" (#15), prontas para casar com as transações.
///
/// À vista, Pix e débito: só a própria transação (`id:`). Numa parcela, vale para a
/// compra inteira: casa com qualquer parcela do mesmo cartão, total de parcelas, fatura
/// da 1ª parcela e descrição, e valor parecido (`_sameInstallmentValue`).
class IgnoredMarks {
  IgnoredMarks(Iterable<String> keys) {
    for (final k in keys) {
      _keys.add(k);
      if (!k.startsWith(_purchasePrefix)) continue;
      // parcela|conta|total|fatura da 1ª|centavos|descrição (a descrição pode ter "|")
      final parts = k.split('|');
      if (parts.length < 6) continue;
      final cents = int.tryParse(parts[4]);
      if (cents == null) continue;
      final group = [...parts.sublist(1, 4), parts.sublist(5).join('|')].join('|');
      (_purchases[group] ??= []).add((k, cents));
    }
  }

  final Set<String> _keys = {};
  final Map<String, List<(String, int)>> _purchases = {};

  bool get isEmpty => _keys.isEmpty;

  /// As marcações que valem para `t` (vazio: nenhuma).
  List<String> of(Tx t) {
    if (!t.isInstallment) {
      final k = 'id:${t.id}';
      return _keys.contains(k) ? [k] : const [];
    }
    final group = '${_purchaseGroup(t)}|${baseDescription(t.description).toLowerCase()}';
    final cents = (t.amount.abs() * 100).round();
    return [
      for (final (k, c) in _purchases[group] ?? const <(String, int)>[])
        if (_sameInstallmentValue(c, cents)) k,
    ];
  }

  bool matches(Tx t) => of(t).isNotEmpty;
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

ClassifiedTx classifyTx(Tx r, {Set<String> ignoredKeys = const {}}) => _classify(r, IgnoredMarks(ignoredKeys));

ClassifiedTx _classify(Tx r, IgnoredMarks ignored) {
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
  if (kind == TxKind.expense && !ignored.isEmpty && ignored.matches(r)) {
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

List<ClassifiedTx> classifyAll(Iterable<Tx> rows, {Set<String> ignoredKeys = const {}}) {
  final marks = IgnoredMarks(ignoredKeys);
  return [for (final r in rows) _classify(r, marks)];
}
