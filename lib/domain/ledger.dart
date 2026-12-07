/// Tudo o que o aparelho guarda, já classificado com as marcações do usuário.
library;

import 'classify.dart';
import 'installments.dart';
import 'labels.dart';
import 'models.dart';
import 'recurring.dart';

class Ledger {
  const Ledger({required this.txs, required this.bills, required this.accounts, this.recurrings = const []});

  final List<ClassifiedTx> txs;
  final List<Bill> bills;
  final Map<String, Account> accounts;

  /// Com o tipo da conta (cartão ou conta corrente) vindo da tabela de contas.
  final List<Recurring> recurrings;

  /// As transações mais as parcelas futuras que o banco ainda não mandou (para as
  /// faturas e o mês; o resumo e as médias usam só as reais).
  List<ClassifiedTx> withProjected(String today) => [...txs, ...projectedInstallments(txs, bills, today)];

  /// A recorrente que esta transação cumpre (null: nenhuma).
  Recurring? recurringOf(ClassifiedTx t) {
    for (final r in recurrings) {
      if (matchesRecurring(t, r)) return r;
    }
    return null;
  }

  /// "Cartão · Nome" da conta `accountId`, com o tipo dado (o nome some se a conta não
  /// existe mais).
  String accountLabelOf(String accountId, String type) => accountLabel(type, accounts[accountId]?.name ?? '');
}
