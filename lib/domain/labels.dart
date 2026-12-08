/// Nomes curtos de bancos e contas para listas, avisos e o log.
library;

import 'models.dart';

/// "1 parcela", "2 parcelas", "0 contas".
String plural(int n, String one, String many) => '$n ${n == 1 ? one : many}';

/// O status de um banco no Meu Pluggy em palavras ("UPDATED" → "Atualizado").
String itemStatusLabel(String status) => switch (status) {
  'UPDATED' => 'Atualizado',
  'UPDATING' => 'Atualizando',
  'OUTDATED' => 'Desatualizado',
  'LOGIN_ERROR' => 'Erro de acesso ao banco',
  'WAITING_USER_INPUT' => 'Esperando uma ação sua',
  'WAITING_USER_ACTION' => 'Esperando uma ação sua',
  '' => 'Sem status',
  _ => 'Com problema',
};

/// O nome sem o sufixo " - ..." ("Banco Exemplo S.A. - IP" → "Banco Exemplo S.A.").
String shortName(String name) => name.split(' - ').first.trim();

/// O nome curto da conta, até 24 caracteres ("Banco Exemplo S.A. - IP" → "Banco Exemplo S.A.").
String accountName(String name) {
  final short = shortName(name);
  return short.length > 24 ? '${short.substring(0, 23)}…' : short;
}

/// "Cartão · Nome" / "Conta · Nome" (nome curto, até 24 caracteres). Se o nome já diz
/// o tipo ("Cartão Platinum"), fica só o nome, sem "Cartão · Cartão Platinum".
String accountLabel(String type, String name) {
  final short = accountName(name);
  final kind = type == accountTypeCredit ? 'Cartão' : 'Conta';
  if (short.toLowerCase().startsWith(kind.toLowerCase())) return short;
  return '$kind${short.isNotEmpty ? ' · $short' : ''}';
}

/// Nome do banco para avisos: o da conta corrente (o do cartão costuma ser o produto,
/// ex. "Platinum"), senão o de qualquer conta, senão o do conector, senão o início do itemId.
String bankLabel(String itemId, PluggyItem? item, List<Account> accounts) {
  final named = accounts.where((a) => a.name.isNotEmpty).toList();
  final bank = named.where((a) => a.type == accountTypeBank);
  final acc = bank.isNotEmpty ? bank.first : (named.isNotEmpty ? named.first : null);
  if (acc != null) return shortName(acc.name);
  final conn = item?.connectorName ?? '';
  if (conn.isNotEmpty && conn != 'MeuPluggy') return conn;
  return 'Banco ${itemId.length > 8 ? itemId.substring(0, 8) : itemId}…';
}
