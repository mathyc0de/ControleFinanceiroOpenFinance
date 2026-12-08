/// Peças para simular respostas da Pluggy: usadas pelo modo demonstração e pelos testes.
/// Só dados sintéticos.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;

/// Resposta JSON (UTF-8) com o status dado.
http.Response jsonResponse(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

/// Compra no cartão (`bill`: a fatura 'YYYY-MM'; `inst`/`total`: parcela n de N).
Map<String, Object?> cardTx(
  String id,
  String date,
  num amount,
  String bill, {
  int? inst,
  int? total,
  String? pd,
  String? description,
  String? category,
  String? status,
}) => {
  'id': id,
  'date': '${date}T15:00:00.000Z',
  'description': description ?? (inst == null ? 'Compra $id' : 'Notebook $inst/$total'),
  'amount': amount,
  'category': ?category,
  'status': ?status,
  'creditCardMetadata': {
    'paymentType': inst == null ? 'SINGLE' : 'INSTALLMENT',
    'billForecastDate': bill,
    'installmentNumber': ?inst,
    'totalInstallments': ?total,
    'purchaseDate': ?pd,
  },
};

/// Pix, débito ou crédito na conta corrente (negativo: saída).
Map<String, Object?> bankTx(String id, String date, num amount, String description, {String? category}) => {
  'id': id,
  'date': '${date}T15:00:00.000Z',
  'description': description,
  'amount': amount,
  'category': ?category,
};

/// Fatura fechada de um cartão.
Map<String, Object?> bill(String id, String due, String closing, num total) => {
  'id': id,
  'dueDate': '${due}T00:00:00.000Z',
  'billClosingDate': '${closing}T00:00:00.000Z',
  'totalAmount': total,
};
