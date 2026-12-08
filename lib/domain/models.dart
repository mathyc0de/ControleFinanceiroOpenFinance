/// Registros guardados no aparelho, já normalizados a partir da Pluggy.
library;

import 'dates.dart';

const String accountTypeBank = 'BANK';
const String accountTypeCredit = 'CREDIT';

/// Status das parcelas previstas pelo app (nunca vem da Pluggy nem vai para o banco local).
const String txStatusProjected = 'PROJECTED';

/// Transação normalizada. `amount` está na moeda da conta: na conta corrente o débito
/// é negativo; no cartão, a compra é positiva e o estorno, negativo.
class Tx {
  const Tx({
    required this.id,
    required this.accountId,
    required this.accountType,
    required this.dateIso,
    required this.amount,
    this.description = '',
    this.status = 'POSTED',
    this.pluggyCategory = '',
    this.paymentType = '',
    this.billMonth = '',
    this.installmentNumber,
    this.totalInstallments,
    this.purchaseDate = '',
    this.counterparty = '',
  });

  final String id;
  final String accountId;
  final String accountType;
  final String dateIso;
  final double amount;
  final String description;
  final String status;
  final String pluggyCategory;

  /// Cartão: SINGLE, CASH, INSTALLMENT… (vazio na conta corrente).
  final String paymentType;

  /// Cartão: mês de vencimento da fatura em que a transação cai ('YYYY-MM').
  final String billMonth;
  final int? installmentNumber;
  final int? totalInstallments;
  final String purchaseDate;
  final String counterparty;

  bool get isCard => accountType == accountTypeCredit;
  bool get isPending => status == 'PENDING';

  /// Parcela futura prevista pelo app (ver `projectedInstallments`).
  bool get isProjected => status == txStatusProjected;
  bool get isInstallment => paymentType == 'INSTALLMENT';

  Tx copyWith({double? amount, String? status, String? purchaseDate, String? description, String? dateIso}) => Tx(
    id: id,
    accountId: accountId,
    accountType: accountType,
    dateIso: dateIso ?? this.dateIso,
    amount: amount ?? this.amount,
    description: description ?? this.description,
    status: status ?? this.status,
    pluggyCategory: pluggyCategory,
    paymentType: paymentType,
    billMonth: billMonth,
    installmentNumber: installmentNumber,
    totalInstallments: totalInstallments,
    purchaseDate: purchaseDate ?? this.purchaseDate,
    counterparty: counterparty,
  );
}

class Account {
  const Account({
    this.id = '',
    this.itemId = '',
    this.name = '',
    this.type = '',
    this.subtype = '',
    this.balance = 0,
    this.creditLimit,
    this.availableCredit,
    this.balanceDueDate = '',
  });

  final String id;
  final String itemId;
  final String name;

  /// BANK ou CREDIT.
  final String type;
  final String subtype;
  final double balance;
  final double? creditLimit;
  final double? availableCredit;
  final String balanceDueDate;

  bool get isCard => type == accountTypeCredit;
}

class Bill {
  const Bill({
    required this.id,
    required this.accountId,
    required this.dueDate,
    required this.closingDate,
    this.totalAmount = 0,
    this.minimumPayment = 0,
  });

  final String id;
  final String accountId;
  final String dueDate;
  final String closingDate;
  final double totalAmount;
  final double minimumPayment;

  /// Vencimento e fechamento são datas válidas. A Pluggy às vezes manda um dos dois
  /// nulo; uma fatura assim não serve para o ciclo nem para a conferência.
  bool get isValid => isIsoDate(dueDate) && isIsoDate(closingDate);

  String get billMonth => isIsoDate(dueDate) ? dueDate.substring(0, 7) : '';
}

/// Estado de um item (um banco) no Meu Pluggy.
class PluggyItem {
  const PluggyItem({
    this.id = '',
    this.status = '',
    this.executionStatus = '',
    this.errorMessage = '',
    this.errorCode = '',
    this.consentExpiresAt = '',
    this.lastUpdatedAt = '',
    this.connectorName = '',
  });

  final String id;
  final String status;
  final String executionStatus;
  final String errorMessage;
  final String errorCode;
  final String consentExpiresAt;
  final String lastUpdatedAt;
  final String connectorName;

  PluggyItem copyWith({
    String? status,
    String? executionStatus,
    String? errorMessage,
    String? consentExpiresAt,
    String? lastUpdatedAt,
  }) => PluggyItem(
    id: id,
    status: status ?? this.status,
    executionStatus: executionStatus ?? this.executionStatus,
    errorMessage: errorMessage ?? this.errorMessage,
    errorCode: errorCode,
    consentExpiresAt: consentExpiresAt ?? this.consentExpiresAt,
    lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
    connectorName: connectorName,
  );
}
