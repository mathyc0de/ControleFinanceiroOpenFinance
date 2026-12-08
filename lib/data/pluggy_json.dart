/// JSON da API da Pluggy -> modelos do domínio. O formato da API é detalhe da fonte de
/// dados: fica aqui, e o domínio só conhece os modelos.
library;

import '../domain/domain.dart';

typedef Json = Map<String, Object?>;

String _str(Object? v) => v == null ? '' : v.toString();

double _num(Object? v) {
  if (v is num) return v.toDouble();
  return double.tryParse(_str(v)) ?? 0;
}

double? _numOrNull(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String && v.isNotEmpty) return double.tryParse(v);
  return null;
}

int? _intOrNull(Object? v) {
  if (v is num) return v.toInt();
  if (v is String && v.isNotEmpty) return int.tryParse(v);
  return null;
}

Json _obj(Object? v) => v is Map ? v.cast<String, Object?>() : const {};

String _day(Object? v) => isoDay(_str(v));

/// Favorecido: o estabelecimento, senão o que vem depois de "|" na descrição
/// (ex.: "Transferência enviada pelo Pix|FULANO"), senão a descrição.
String counterpartyOf(Json t) {
  final merchant = _obj(t['merchant']);
  final name = _str(merchant['businessName']).isNotEmpty ? _str(merchant['businessName']) : _str(merchant['name']);
  if (name.isNotEmpty) return name;
  final desc = _str(t['description']);
  final i = desc.indexOf('|');
  if (i >= 0) return desc.substring(i + 1).trim();
  return desc.trim();
}

/// Valor na moeda da conta. Numa compra em moeda estrangeira, `amount` vem na moeda
/// da compra (ex.: 20 com currencyCode USD) e o valor em reais vem em `amountInAccountCurrency`.
double amountInAccountCurrency(Json t) {
  final converted = t['amountInAccountCurrency'];
  final c = _numOrNull(converted);
  if (c != null && c.isFinite) return c;
  return _num(t['amount']);
}

Tx normalizePluggyTx(Json t, Account account) {
  final cc = _obj(t['creditCardMetadata']);
  return Tx(
    id: _str(t['id']),
    accountId: account.id,
    accountType: account.type,
    dateIso: _str(t['date']),
    description: _str(t['description']),
    amount: amountInAccountCurrency(t),
    status: _str(t['status']).isEmpty ? 'POSTED' : _str(t['status']),
    pluggyCategory: _str(t['category']),
    paymentType: _str(cc['paymentType']),
    billMonth: _str(cc['billForecastDate']),
    installmentNumber: _intOrNull(cc['installmentNumber']),
    totalInstallments: _intOrNull(cc['totalInstallments']),
    purchaseDate: _str(cc['purchaseDate']),
    counterparty: counterpartyOf(t),
  );
}

Bill normalizeBill(String accountId, Json b) => Bill(
  id: _str(b['id']),
  accountId: accountId,
  dueDate: _day(b['dueDate']),
  closingDate: _day(b['billClosingDate']),
  totalAmount: _num(b['totalAmount']),
  minimumPayment: _num(b['minimumPaymentAmount']),
);

Account normalizeAccount(String itemId, Json a) {
  final cd = _obj(a['creditData']);
  return Account(
    id: _str(a['id']),
    itemId: itemId,
    name: _str(a['name']),
    type: _str(a['type']),
    subtype: _str(a['subtype']),
    balance: _num(a['balance']),
    creditLimit: _numOrNull(cd['creditLimit']),
    availableCredit: _numOrNull(cd['availableCreditLimit']),
    balanceDueDate: _str(cd['balanceDueDate']),
  );
}

PluggyItem normalizeItem(Json i) {
  final error = _obj(i['error']);
  return PluggyItem(
    id: _str(i['id']),
    status: _str(i['status']),
    executionStatus: _str(i['executionStatus']),
    errorMessage: _str(error['message']),
    errorCode: _str(error['code']),
    consentExpiresAt: _str(i['consentExpiresAt']),
    lastUpdatedAt: _str(i['lastUpdatedAt']),
    connectorName: _str(_obj(i['connector'])['name']),
  );
}
