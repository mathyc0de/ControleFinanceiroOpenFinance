/// Resultado de uma execução do sync (o que vai para o log e para a tela).
library;

import 'labels.dart';

enum SyncStatus {
  ok,
  partial,
  error;

  static SyncStatus parse(String s) => values.firstWhere((v) => v.name == s, orElse: () => error);
}

class SyncResult {
  const SyncResult({
    required this.status,
    required this.startedAt,
    required this.finishedAt,
    this.errors = const [],
    this.transactions = 0,
    this.accounts = 0,
  });

  final SyncStatus status;
  final DateTime startedAt;
  final DateTime finishedAt;

  /// Avisos e erros, um por linha, já com o nome do banco/conta.
  final List<String> errors;

  /// Transações e contas lidas da Pluggy nesta execução.
  final int transactions;
  final int accounts;

  /// "Sincronizado: 120 transações de 3 contas."
  String get summary {
    final s = switch (status) {
      SyncStatus.ok => 'Sincronizado',
      SyncStatus.partial => 'Sincronizado com avisos',
      SyncStatus.error => 'Falhou',
    };
    return '$s: ${plural(transactions, 'transação', 'transações')} de ${plural(accounts, 'conta', 'contas')}.';
  }
}
