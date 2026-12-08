/// Resultado de uma execução do sync (o que vai para o log e para a tela).
library;

import 'labels.dart';

/// Separa a mensagem para a pessoa do detalhe técnico (código HTTP, rota, exceção), que
/// fica só no log de sincronização.
const String technicalDetailMarker = ' (detalhe técnico: ';

/// "mensagem (detalhe técnico: GET /bills → HTTP 500)" ou só a mensagem.
String withTechnicalDetail(String message, String? detail) =>
    detail == null || detail.isEmpty ? message : '$message$technicalDetailMarker$detail)';

/// A mensagem sem o detalhe técnico, para os avisos na tela.
String withoutTechnicalDetail(String error) {
  final i = error.indexOf(technicalDetailMarker);
  return i < 0 ? error : error.substring(0, i);
}

/// A Pluggy recusou o Client ID/Secret: a tela oferece "Revisar credenciais".
const String credentialsRefusedMessage = 'A Pluggy recusou o Client ID ou o Client Secret. Revise as credenciais.';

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

  /// A execução falhou porque a Pluggy recusou as credenciais.
  bool get credentialsRefused =>
      status == SyncStatus.error && errors.any((e) => e.startsWith(credentialsRefusedMessage));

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
