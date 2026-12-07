// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'db.dart';

// ignore_for_file: type=lint
class $TransactionsTable extends Transactions with TableInfo<$TransactionsTable, TxRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountTypeMeta = const VerificationMeta('accountType');
  @override
  late final GeneratedColumn<String> accountType = GeneratedColumn<String>(
    'account_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateIsoMeta = const VerificationMeta('dateIso');
  @override
  late final GeneratedColumn<String> dateIso = GeneratedColumn<String>(
    'date_iso',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('POSTED'),
  );
  static const VerificationMeta _pluggyCategoryMeta = const VerificationMeta('pluggyCategory');
  @override
  late final GeneratedColumn<String> pluggyCategory = GeneratedColumn<String>(
    'pluggy_category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _paymentTypeMeta = const VerificationMeta('paymentType');
  @override
  late final GeneratedColumn<String> paymentType = GeneratedColumn<String>(
    'payment_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _billMonthMeta = const VerificationMeta('billMonth');
  @override
  late final GeneratedColumn<String> billMonth = GeneratedColumn<String>(
    'bill_month',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _installmentNumberMeta = const VerificationMeta('installmentNumber');
  @override
  late final GeneratedColumn<int> installmentNumber = GeneratedColumn<int>(
    'installment_number',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalInstallmentsMeta = const VerificationMeta('totalInstallments');
  @override
  late final GeneratedColumn<int> totalInstallments = GeneratedColumn<int>(
    'total_installments',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _purchaseDateMeta = const VerificationMeta('purchaseDate');
  @override
  late final GeneratedColumn<String> purchaseDate = GeneratedColumn<String>(
    'purchase_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _counterpartyMeta = const VerificationMeta('counterparty');
  @override
  late final GeneratedColumn<String> counterparty = GeneratedColumn<String>(
    'counterparty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    accountType,
    dateIso,
    amount,
    description,
    status,
    pluggyCategory,
    paymentType,
    billMonth,
    installmentNumber,
    totalInstallments,
    purchaseDate,
    counterparty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transactions';
  @override
  VerificationContext validateIntegrity(Insertable<TxRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta, accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('account_type')) {
      context.handle(_accountTypeMeta, accountType.isAcceptableOrUnknown(data['account_type']!, _accountTypeMeta));
    } else if (isInserting) {
      context.missing(_accountTypeMeta);
    }
    if (data.containsKey('date_iso')) {
      context.handle(_dateIsoMeta, dateIso.isAcceptableOrUnknown(data['date_iso']!, _dateIsoMeta));
    } else if (isInserting) {
      context.missing(_dateIsoMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(_amountMeta, amount.isAcceptableOrUnknown(data['amount']!, _amountMeta));
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('description')) {
      context.handle(_descriptionMeta, description.isAcceptableOrUnknown(data['description']!, _descriptionMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('pluggy_category')) {
      context.handle(
        _pluggyCategoryMeta,
        pluggyCategory.isAcceptableOrUnknown(data['pluggy_category']!, _pluggyCategoryMeta),
      );
    }
    if (data.containsKey('payment_type')) {
      context.handle(_paymentTypeMeta, paymentType.isAcceptableOrUnknown(data['payment_type']!, _paymentTypeMeta));
    }
    if (data.containsKey('bill_month')) {
      context.handle(_billMonthMeta, billMonth.isAcceptableOrUnknown(data['bill_month']!, _billMonthMeta));
    }
    if (data.containsKey('installment_number')) {
      context.handle(
        _installmentNumberMeta,
        installmentNumber.isAcceptableOrUnknown(data['installment_number']!, _installmentNumberMeta),
      );
    }
    if (data.containsKey('total_installments')) {
      context.handle(
        _totalInstallmentsMeta,
        totalInstallments.isAcceptableOrUnknown(data['total_installments']!, _totalInstallmentsMeta),
      );
    }
    if (data.containsKey('purchase_date')) {
      context.handle(_purchaseDateMeta, purchaseDate.isAcceptableOrUnknown(data['purchase_date']!, _purchaseDateMeta));
    }
    if (data.containsKey('counterparty')) {
      context.handle(_counterpartyMeta, counterparty.isAcceptableOrUnknown(data['counterparty']!, _counterpartyMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TxRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TxRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      accountId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}account_id'])!,
      accountType: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}account_type'])!,
      dateIso: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}date_iso'])!,
      amount: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}amount'])!,
      description: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}description'])!,
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      pluggyCategory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pluggy_category'],
      )!,
      paymentType: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}payment_type'])!,
      billMonth: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}bill_month'])!,
      installmentNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}installment_number'],
      ),
      totalInstallments: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_installments'],
      ),
      purchaseDate: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}purchase_date'])!,
      counterparty: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}counterparty'])!,
    );
  }

  @override
  $TransactionsTable createAlias(String alias) {
    return $TransactionsTable(attachedDatabase, alias);
  }
}

class TxRow extends DataClass implements Insertable<TxRow> {
  final String id;
  final String accountId;
  final String accountType;
  final String dateIso;
  final double amount;
  final String description;
  final String status;
  final String pluggyCategory;
  final String paymentType;
  final String billMonth;
  final int? installmentNumber;
  final int? totalInstallments;
  final String purchaseDate;
  final String counterparty;
  const TxRow({
    required this.id,
    required this.accountId,
    required this.accountType,
    required this.dateIso,
    required this.amount,
    required this.description,
    required this.status,
    required this.pluggyCategory,
    required this.paymentType,
    required this.billMonth,
    this.installmentNumber,
    this.totalInstallments,
    required this.purchaseDate,
    required this.counterparty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    map['account_type'] = Variable<String>(accountType);
    map['date_iso'] = Variable<String>(dateIso);
    map['amount'] = Variable<double>(amount);
    map['description'] = Variable<String>(description);
    map['status'] = Variable<String>(status);
    map['pluggy_category'] = Variable<String>(pluggyCategory);
    map['payment_type'] = Variable<String>(paymentType);
    map['bill_month'] = Variable<String>(billMonth);
    if (!nullToAbsent || installmentNumber != null) {
      map['installment_number'] = Variable<int>(installmentNumber);
    }
    if (!nullToAbsent || totalInstallments != null) {
      map['total_installments'] = Variable<int>(totalInstallments);
    }
    map['purchase_date'] = Variable<String>(purchaseDate);
    map['counterparty'] = Variable<String>(counterparty);
    return map;
  }

  TransactionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      accountType: Value(accountType),
      dateIso: Value(dateIso),
      amount: Value(amount),
      description: Value(description),
      status: Value(status),
      pluggyCategory: Value(pluggyCategory),
      paymentType: Value(paymentType),
      billMonth: Value(billMonth),
      installmentNumber: installmentNumber == null && nullToAbsent ? const Value.absent() : Value(installmentNumber),
      totalInstallments: totalInstallments == null && nullToAbsent ? const Value.absent() : Value(totalInstallments),
      purchaseDate: Value(purchaseDate),
      counterparty: Value(counterparty),
    );
  }

  factory TxRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TxRow(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      accountType: serializer.fromJson<String>(json['accountType']),
      dateIso: serializer.fromJson<String>(json['dateIso']),
      amount: serializer.fromJson<double>(json['amount']),
      description: serializer.fromJson<String>(json['description']),
      status: serializer.fromJson<String>(json['status']),
      pluggyCategory: serializer.fromJson<String>(json['pluggyCategory']),
      paymentType: serializer.fromJson<String>(json['paymentType']),
      billMonth: serializer.fromJson<String>(json['billMonth']),
      installmentNumber: serializer.fromJson<int?>(json['installmentNumber']),
      totalInstallments: serializer.fromJson<int?>(json['totalInstallments']),
      purchaseDate: serializer.fromJson<String>(json['purchaseDate']),
      counterparty: serializer.fromJson<String>(json['counterparty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'accountType': serializer.toJson<String>(accountType),
      'dateIso': serializer.toJson<String>(dateIso),
      'amount': serializer.toJson<double>(amount),
      'description': serializer.toJson<String>(description),
      'status': serializer.toJson<String>(status),
      'pluggyCategory': serializer.toJson<String>(pluggyCategory),
      'paymentType': serializer.toJson<String>(paymentType),
      'billMonth': serializer.toJson<String>(billMonth),
      'installmentNumber': serializer.toJson<int?>(installmentNumber),
      'totalInstallments': serializer.toJson<int?>(totalInstallments),
      'purchaseDate': serializer.toJson<String>(purchaseDate),
      'counterparty': serializer.toJson<String>(counterparty),
    };
  }

  TxRow copyWith({
    String? id,
    String? accountId,
    String? accountType,
    String? dateIso,
    double? amount,
    String? description,
    String? status,
    String? pluggyCategory,
    String? paymentType,
    String? billMonth,
    Value<int?> installmentNumber = const Value.absent(),
    Value<int?> totalInstallments = const Value.absent(),
    String? purchaseDate,
    String? counterparty,
  }) => TxRow(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    accountType: accountType ?? this.accountType,
    dateIso: dateIso ?? this.dateIso,
    amount: amount ?? this.amount,
    description: description ?? this.description,
    status: status ?? this.status,
    pluggyCategory: pluggyCategory ?? this.pluggyCategory,
    paymentType: paymentType ?? this.paymentType,
    billMonth: billMonth ?? this.billMonth,
    installmentNumber: installmentNumber.present ? installmentNumber.value : this.installmentNumber,
    totalInstallments: totalInstallments.present ? totalInstallments.value : this.totalInstallments,
    purchaseDate: purchaseDate ?? this.purchaseDate,
    counterparty: counterparty ?? this.counterparty,
  );
  TxRow copyWithCompanion(TransactionsCompanion data) {
    return TxRow(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      accountType: data.accountType.present ? data.accountType.value : this.accountType,
      dateIso: data.dateIso.present ? data.dateIso.value : this.dateIso,
      amount: data.amount.present ? data.amount.value : this.amount,
      description: data.description.present ? data.description.value : this.description,
      status: data.status.present ? data.status.value : this.status,
      pluggyCategory: data.pluggyCategory.present ? data.pluggyCategory.value : this.pluggyCategory,
      paymentType: data.paymentType.present ? data.paymentType.value : this.paymentType,
      billMonth: data.billMonth.present ? data.billMonth.value : this.billMonth,
      installmentNumber: data.installmentNumber.present ? data.installmentNumber.value : this.installmentNumber,
      totalInstallments: data.totalInstallments.present ? data.totalInstallments.value : this.totalInstallments,
      purchaseDate: data.purchaseDate.present ? data.purchaseDate.value : this.purchaseDate,
      counterparty: data.counterparty.present ? data.counterparty.value : this.counterparty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TxRow(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('accountType: $accountType, ')
          ..write('dateIso: $dateIso, ')
          ..write('amount: $amount, ')
          ..write('description: $description, ')
          ..write('status: $status, ')
          ..write('pluggyCategory: $pluggyCategory, ')
          ..write('paymentType: $paymentType, ')
          ..write('billMonth: $billMonth, ')
          ..write('installmentNumber: $installmentNumber, ')
          ..write('totalInstallments: $totalInstallments, ')
          ..write('purchaseDate: $purchaseDate, ')
          ..write('counterparty: $counterparty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    accountType,
    dateIso,
    amount,
    description,
    status,
    pluggyCategory,
    paymentType,
    billMonth,
    installmentNumber,
    totalInstallments,
    purchaseDate,
    counterparty,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TxRow &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.accountType == this.accountType &&
          other.dateIso == this.dateIso &&
          other.amount == this.amount &&
          other.description == this.description &&
          other.status == this.status &&
          other.pluggyCategory == this.pluggyCategory &&
          other.paymentType == this.paymentType &&
          other.billMonth == this.billMonth &&
          other.installmentNumber == this.installmentNumber &&
          other.totalInstallments == this.totalInstallments &&
          other.purchaseDate == this.purchaseDate &&
          other.counterparty == this.counterparty);
}

class TransactionsCompanion extends UpdateCompanion<TxRow> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<String> accountType;
  final Value<String> dateIso;
  final Value<double> amount;
  final Value<String> description;
  final Value<String> status;
  final Value<String> pluggyCategory;
  final Value<String> paymentType;
  final Value<String> billMonth;
  final Value<int?> installmentNumber;
  final Value<int?> totalInstallments;
  final Value<String> purchaseDate;
  final Value<String> counterparty;
  final Value<int> rowid;
  const TransactionsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.accountType = const Value.absent(),
    this.dateIso = const Value.absent(),
    this.amount = const Value.absent(),
    this.description = const Value.absent(),
    this.status = const Value.absent(),
    this.pluggyCategory = const Value.absent(),
    this.paymentType = const Value.absent(),
    this.billMonth = const Value.absent(),
    this.installmentNumber = const Value.absent(),
    this.totalInstallments = const Value.absent(),
    this.purchaseDate = const Value.absent(),
    this.counterparty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionsCompanion.insert({
    required String id,
    required String accountId,
    required String accountType,
    required String dateIso,
    required double amount,
    this.description = const Value.absent(),
    this.status = const Value.absent(),
    this.pluggyCategory = const Value.absent(),
    this.paymentType = const Value.absent(),
    this.billMonth = const Value.absent(),
    this.installmentNumber = const Value.absent(),
    this.totalInstallments = const Value.absent(),
    this.purchaseDate = const Value.absent(),
    this.counterparty = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       accountType = Value(accountType),
       dateIso = Value(dateIso),
       amount = Value(amount);
  static Insertable<TxRow> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<String>? accountType,
    Expression<String>? dateIso,
    Expression<double>? amount,
    Expression<String>? description,
    Expression<String>? status,
    Expression<String>? pluggyCategory,
    Expression<String>? paymentType,
    Expression<String>? billMonth,
    Expression<int>? installmentNumber,
    Expression<int>? totalInstallments,
    Expression<String>? purchaseDate,
    Expression<String>? counterparty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (accountType != null) 'account_type': accountType,
      if (dateIso != null) 'date_iso': dateIso,
      if (amount != null) 'amount': amount,
      if (description != null) 'description': description,
      if (status != null) 'status': status,
      if (pluggyCategory != null) 'pluggy_category': pluggyCategory,
      if (paymentType != null) 'payment_type': paymentType,
      if (billMonth != null) 'bill_month': billMonth,
      if (installmentNumber != null) 'installment_number': installmentNumber,
      if (totalInstallments != null) 'total_installments': totalInstallments,
      if (purchaseDate != null) 'purchase_date': purchaseDate,
      if (counterparty != null) 'counterparty': counterparty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionsCompanion copyWith({
    Value<String>? id,
    Value<String>? accountId,
    Value<String>? accountType,
    Value<String>? dateIso,
    Value<double>? amount,
    Value<String>? description,
    Value<String>? status,
    Value<String>? pluggyCategory,
    Value<String>? paymentType,
    Value<String>? billMonth,
    Value<int?>? installmentNumber,
    Value<int?>? totalInstallments,
    Value<String>? purchaseDate,
    Value<String>? counterparty,
    Value<int>? rowid,
  }) {
    return TransactionsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      accountType: accountType ?? this.accountType,
      dateIso: dateIso ?? this.dateIso,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      status: status ?? this.status,
      pluggyCategory: pluggyCategory ?? this.pluggyCategory,
      paymentType: paymentType ?? this.paymentType,
      billMonth: billMonth ?? this.billMonth,
      installmentNumber: installmentNumber ?? this.installmentNumber,
      totalInstallments: totalInstallments ?? this.totalInstallments,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      counterparty: counterparty ?? this.counterparty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (accountType.present) {
      map['account_type'] = Variable<String>(accountType.value);
    }
    if (dateIso.present) {
      map['date_iso'] = Variable<String>(dateIso.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (pluggyCategory.present) {
      map['pluggy_category'] = Variable<String>(pluggyCategory.value);
    }
    if (paymentType.present) {
      map['payment_type'] = Variable<String>(paymentType.value);
    }
    if (billMonth.present) {
      map['bill_month'] = Variable<String>(billMonth.value);
    }
    if (installmentNumber.present) {
      map['installment_number'] = Variable<int>(installmentNumber.value);
    }
    if (totalInstallments.present) {
      map['total_installments'] = Variable<int>(totalInstallments.value);
    }
    if (purchaseDate.present) {
      map['purchase_date'] = Variable<String>(purchaseDate.value);
    }
    if (counterparty.present) {
      map['counterparty'] = Variable<String>(counterparty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('accountType: $accountType, ')
          ..write('dateIso: $dateIso, ')
          ..write('amount: $amount, ')
          ..write('description: $description, ')
          ..write('status: $status, ')
          ..write('pluggyCategory: $pluggyCategory, ')
          ..write('paymentType: $paymentType, ')
          ..write('billMonth: $billMonth, ')
          ..write('installmentNumber: $installmentNumber, ')
          ..write('totalInstallments: $totalInstallments, ')
          ..write('purchaseDate: $purchaseDate, ')
          ..write('counterparty: $counterparty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AccountsTable extends Accounts with TableInfo<$AccountsTable, AccountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subtypeMeta = const VerificationMeta('subtype');
  @override
  late final GeneratedColumn<String> subtype = GeneratedColumn<String>(
    'subtype',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _balanceMeta = const VerificationMeta('balance');
  @override
  late final GeneratedColumn<double> balance = GeneratedColumn<double>(
    'balance',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _creditLimitMeta = const VerificationMeta('creditLimit');
  @override
  late final GeneratedColumn<double> creditLimit = GeneratedColumn<double>(
    'credit_limit',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _availableCreditMeta = const VerificationMeta('availableCredit');
  @override
  late final GeneratedColumn<double> availableCredit = GeneratedColumn<double>(
    'available_credit',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _balanceDueDateMeta = const VerificationMeta('balanceDueDate');
  @override
  late final GeneratedColumn<String> balanceDueDate = GeneratedColumn<String>(
    'balance_due_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    itemId,
    name,
    type,
    subtype,
    balance,
    creditLimit,
    availableCredit,
    balanceDueDate,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(Insertable<AccountRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta, itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    }
    if (data.containsKey('type')) {
      context.handle(_typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('subtype')) {
      context.handle(_subtypeMeta, subtype.isAcceptableOrUnknown(data['subtype']!, _subtypeMeta));
    }
    if (data.containsKey('balance')) {
      context.handle(_balanceMeta, balance.isAcceptableOrUnknown(data['balance']!, _balanceMeta));
    }
    if (data.containsKey('credit_limit')) {
      context.handle(_creditLimitMeta, creditLimit.isAcceptableOrUnknown(data['credit_limit']!, _creditLimitMeta));
    }
    if (data.containsKey('available_credit')) {
      context.handle(
        _availableCreditMeta,
        availableCredit.isAcceptableOrUnknown(data['available_credit']!, _availableCreditMeta),
      );
    }
    if (data.containsKey('balance_due_date')) {
      context.handle(
        _balanceDueDateMeta,
        balanceDueDate.isAcceptableOrUnknown(data['balance_due_date']!, _balanceDueDateMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AccountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      itemId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}item_id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      type: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      subtype: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}subtype'])!,
      balance: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}balance'])!,
      creditLimit: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}credit_limit']),
      availableCredit: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}available_credit'],
      ),
      balanceDueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}balance_due_date'],
      )!,
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }
}

class AccountRow extends DataClass implements Insertable<AccountRow> {
  final String id;
  final String itemId;
  final String name;
  final String type;
  final String subtype;
  final double balance;
  final double? creditLimit;
  final double? availableCredit;
  final String balanceDueDate;
  const AccountRow({
    required this.id,
    required this.itemId,
    required this.name,
    required this.type,
    required this.subtype,
    required this.balance,
    this.creditLimit,
    this.availableCredit,
    required this.balanceDueDate,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['item_id'] = Variable<String>(itemId);
    map['name'] = Variable<String>(name);
    map['type'] = Variable<String>(type);
    map['subtype'] = Variable<String>(subtype);
    map['balance'] = Variable<double>(balance);
    if (!nullToAbsent || creditLimit != null) {
      map['credit_limit'] = Variable<double>(creditLimit);
    }
    if (!nullToAbsent || availableCredit != null) {
      map['available_credit'] = Variable<double>(availableCredit);
    }
    map['balance_due_date'] = Variable<String>(balanceDueDate);
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      itemId: Value(itemId),
      name: Value(name),
      type: Value(type),
      subtype: Value(subtype),
      balance: Value(balance),
      creditLimit: creditLimit == null && nullToAbsent ? const Value.absent() : Value(creditLimit),
      availableCredit: availableCredit == null && nullToAbsent ? const Value.absent() : Value(availableCredit),
      balanceDueDate: Value(balanceDueDate),
    );
  }

  factory AccountRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountRow(
      id: serializer.fromJson<String>(json['id']),
      itemId: serializer.fromJson<String>(json['itemId']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String>(json['type']),
      subtype: serializer.fromJson<String>(json['subtype']),
      balance: serializer.fromJson<double>(json['balance']),
      creditLimit: serializer.fromJson<double?>(json['creditLimit']),
      availableCredit: serializer.fromJson<double?>(json['availableCredit']),
      balanceDueDate: serializer.fromJson<String>(json['balanceDueDate']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'itemId': serializer.toJson<String>(itemId),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(type),
      'subtype': serializer.toJson<String>(subtype),
      'balance': serializer.toJson<double>(balance),
      'creditLimit': serializer.toJson<double?>(creditLimit),
      'availableCredit': serializer.toJson<double?>(availableCredit),
      'balanceDueDate': serializer.toJson<String>(balanceDueDate),
    };
  }

  AccountRow copyWith({
    String? id,
    String? itemId,
    String? name,
    String? type,
    String? subtype,
    double? balance,
    Value<double?> creditLimit = const Value.absent(),
    Value<double?> availableCredit = const Value.absent(),
    String? balanceDueDate,
  }) => AccountRow(
    id: id ?? this.id,
    itemId: itemId ?? this.itemId,
    name: name ?? this.name,
    type: type ?? this.type,
    subtype: subtype ?? this.subtype,
    balance: balance ?? this.balance,
    creditLimit: creditLimit.present ? creditLimit.value : this.creditLimit,
    availableCredit: availableCredit.present ? availableCredit.value : this.availableCredit,
    balanceDueDate: balanceDueDate ?? this.balanceDueDate,
  );
  AccountRow copyWithCompanion(AccountsCompanion data) {
    return AccountRow(
      id: data.id.present ? data.id.value : this.id,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      subtype: data.subtype.present ? data.subtype.value : this.subtype,
      balance: data.balance.present ? data.balance.value : this.balance,
      creditLimit: data.creditLimit.present ? data.creditLimit.value : this.creditLimit,
      availableCredit: data.availableCredit.present ? data.availableCredit.value : this.availableCredit,
      balanceDueDate: data.balanceDueDate.present ? data.balanceDueDate.value : this.balanceDueDate,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountRow(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('subtype: $subtype, ')
          ..write('balance: $balance, ')
          ..write('creditLimit: $creditLimit, ')
          ..write('availableCredit: $availableCredit, ')
          ..write('balanceDueDate: $balanceDueDate')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, itemId, name, type, subtype, balance, creditLimit, availableCredit, balanceDueDate);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountRow &&
          other.id == this.id &&
          other.itemId == this.itemId &&
          other.name == this.name &&
          other.type == this.type &&
          other.subtype == this.subtype &&
          other.balance == this.balance &&
          other.creditLimit == this.creditLimit &&
          other.availableCredit == this.availableCredit &&
          other.balanceDueDate == this.balanceDueDate);
}

class AccountsCompanion extends UpdateCompanion<AccountRow> {
  final Value<String> id;
  final Value<String> itemId;
  final Value<String> name;
  final Value<String> type;
  final Value<String> subtype;
  final Value<double> balance;
  final Value<double?> creditLimit;
  final Value<double?> availableCredit;
  final Value<String> balanceDueDate;
  final Value<int> rowid;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.itemId = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.subtype = const Value.absent(),
    this.balance = const Value.absent(),
    this.creditLimit = const Value.absent(),
    this.availableCredit = const Value.absent(),
    this.balanceDueDate = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsCompanion.insert({
    required String id,
    required String itemId,
    this.name = const Value.absent(),
    required String type,
    this.subtype = const Value.absent(),
    this.balance = const Value.absent(),
    this.creditLimit = const Value.absent(),
    this.availableCredit = const Value.absent(),
    this.balanceDueDate = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       itemId = Value(itemId),
       type = Value(type);
  static Insertable<AccountRow> custom({
    Expression<String>? id,
    Expression<String>? itemId,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? subtype,
    Expression<double>? balance,
    Expression<double>? creditLimit,
    Expression<double>? availableCredit,
    Expression<String>? balanceDueDate,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (itemId != null) 'item_id': itemId,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (subtype != null) 'subtype': subtype,
      if (balance != null) 'balance': balance,
      if (creditLimit != null) 'credit_limit': creditLimit,
      if (availableCredit != null) 'available_credit': availableCredit,
      if (balanceDueDate != null) 'balance_due_date': balanceDueDate,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsCompanion copyWith({
    Value<String>? id,
    Value<String>? itemId,
    Value<String>? name,
    Value<String>? type,
    Value<String>? subtype,
    Value<double>? balance,
    Value<double?>? creditLimit,
    Value<double?>? availableCredit,
    Value<String>? balanceDueDate,
    Value<int>? rowid,
  }) {
    return AccountsCompanion(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      name: name ?? this.name,
      type: type ?? this.type,
      subtype: subtype ?? this.subtype,
      balance: balance ?? this.balance,
      creditLimit: creditLimit ?? this.creditLimit,
      availableCredit: availableCredit ?? this.availableCredit,
      balanceDueDate: balanceDueDate ?? this.balanceDueDate,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (subtype.present) {
      map['subtype'] = Variable<String>(subtype.value);
    }
    if (balance.present) {
      map['balance'] = Variable<double>(balance.value);
    }
    if (creditLimit.present) {
      map['credit_limit'] = Variable<double>(creditLimit.value);
    }
    if (availableCredit.present) {
      map['available_credit'] = Variable<double>(availableCredit.value);
    }
    if (balanceDueDate.present) {
      map['balance_due_date'] = Variable<String>(balanceDueDate.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('subtype: $subtype, ')
          ..write('balance: $balance, ')
          ..write('creditLimit: $creditLimit, ')
          ..write('availableCredit: $availableCredit, ')
          ..write('balanceDueDate: $balanceDueDate, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BillsTable extends Bills with TableInfo<$BillsTable, BillRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BillsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueDateMeta = const VerificationMeta('dueDate');
  @override
  late final GeneratedColumn<String> dueDate = GeneratedColumn<String>(
    'due_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _closingDateMeta = const VerificationMeta('closingDate');
  @override
  late final GeneratedColumn<String> closingDate = GeneratedColumn<String>(
    'closing_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalAmountMeta = const VerificationMeta('totalAmount');
  @override
  late final GeneratedColumn<double> totalAmount = GeneratedColumn<double>(
    'total_amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _minimumPaymentMeta = const VerificationMeta('minimumPayment');
  @override
  late final GeneratedColumn<double> minimumPayment = GeneratedColumn<double>(
    'minimum_payment',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [id, accountId, dueDate, closingDate, totalAmount, minimumPayment];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bills';
  @override
  VerificationContext validateIntegrity(Insertable<BillRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta, accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('due_date')) {
      context.handle(_dueDateMeta, dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta));
    } else if (isInserting) {
      context.missing(_dueDateMeta);
    }
    if (data.containsKey('closing_date')) {
      context.handle(_closingDateMeta, closingDate.isAcceptableOrUnknown(data['closing_date']!, _closingDateMeta));
    } else if (isInserting) {
      context.missing(_closingDateMeta);
    }
    if (data.containsKey('total_amount')) {
      context.handle(_totalAmountMeta, totalAmount.isAcceptableOrUnknown(data['total_amount']!, _totalAmountMeta));
    }
    if (data.containsKey('minimum_payment')) {
      context.handle(
        _minimumPaymentMeta,
        minimumPayment.isAcceptableOrUnknown(data['minimum_payment']!, _minimumPaymentMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BillRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BillRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      accountId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}account_id'])!,
      dueDate: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}due_date'])!,
      closingDate: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}closing_date'])!,
      totalAmount: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}total_amount'])!,
      minimumPayment: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}minimum_payment'],
      )!,
    );
  }

  @override
  $BillsTable createAlias(String alias) {
    return $BillsTable(attachedDatabase, alias);
  }
}

class BillRow extends DataClass implements Insertable<BillRow> {
  final String id;
  final String accountId;
  final String dueDate;
  final String closingDate;
  final double totalAmount;
  final double minimumPayment;
  const BillRow({
    required this.id,
    required this.accountId,
    required this.dueDate,
    required this.closingDate,
    required this.totalAmount,
    required this.minimumPayment,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    map['due_date'] = Variable<String>(dueDate);
    map['closing_date'] = Variable<String>(closingDate);
    map['total_amount'] = Variable<double>(totalAmount);
    map['minimum_payment'] = Variable<double>(minimumPayment);
    return map;
  }

  BillsCompanion toCompanion(bool nullToAbsent) {
    return BillsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      dueDate: Value(dueDate),
      closingDate: Value(closingDate),
      totalAmount: Value(totalAmount),
      minimumPayment: Value(minimumPayment),
    );
  }

  factory BillRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BillRow(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      dueDate: serializer.fromJson<String>(json['dueDate']),
      closingDate: serializer.fromJson<String>(json['closingDate']),
      totalAmount: serializer.fromJson<double>(json['totalAmount']),
      minimumPayment: serializer.fromJson<double>(json['minimumPayment']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'dueDate': serializer.toJson<String>(dueDate),
      'closingDate': serializer.toJson<String>(closingDate),
      'totalAmount': serializer.toJson<double>(totalAmount),
      'minimumPayment': serializer.toJson<double>(minimumPayment),
    };
  }

  BillRow copyWith({
    String? id,
    String? accountId,
    String? dueDate,
    String? closingDate,
    double? totalAmount,
    double? minimumPayment,
  }) => BillRow(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    dueDate: dueDate ?? this.dueDate,
    closingDate: closingDate ?? this.closingDate,
    totalAmount: totalAmount ?? this.totalAmount,
    minimumPayment: minimumPayment ?? this.minimumPayment,
  );
  BillRow copyWithCompanion(BillsCompanion data) {
    return BillRow(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      closingDate: data.closingDate.present ? data.closingDate.value : this.closingDate,
      totalAmount: data.totalAmount.present ? data.totalAmount.value : this.totalAmount,
      minimumPayment: data.minimumPayment.present ? data.minimumPayment.value : this.minimumPayment,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BillRow(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('dueDate: $dueDate, ')
          ..write('closingDate: $closingDate, ')
          ..write('totalAmount: $totalAmount, ')
          ..write('minimumPayment: $minimumPayment')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, accountId, dueDate, closingDate, totalAmount, minimumPayment);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BillRow &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.dueDate == this.dueDate &&
          other.closingDate == this.closingDate &&
          other.totalAmount == this.totalAmount &&
          other.minimumPayment == this.minimumPayment);
}

class BillsCompanion extends UpdateCompanion<BillRow> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<String> dueDate;
  final Value<String> closingDate;
  final Value<double> totalAmount;
  final Value<double> minimumPayment;
  final Value<int> rowid;
  const BillsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.closingDate = const Value.absent(),
    this.totalAmount = const Value.absent(),
    this.minimumPayment = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BillsCompanion.insert({
    required String id,
    required String accountId,
    required String dueDate,
    required String closingDate,
    this.totalAmount = const Value.absent(),
    this.minimumPayment = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       dueDate = Value(dueDate),
       closingDate = Value(closingDate);
  static Insertable<BillRow> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<String>? dueDate,
    Expression<String>? closingDate,
    Expression<double>? totalAmount,
    Expression<double>? minimumPayment,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (dueDate != null) 'due_date': dueDate,
      if (closingDate != null) 'closing_date': closingDate,
      if (totalAmount != null) 'total_amount': totalAmount,
      if (minimumPayment != null) 'minimum_payment': minimumPayment,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BillsCompanion copyWith({
    Value<String>? id,
    Value<String>? accountId,
    Value<String>? dueDate,
    Value<String>? closingDate,
    Value<double>? totalAmount,
    Value<double>? minimumPayment,
    Value<int>? rowid,
  }) {
    return BillsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      dueDate: dueDate ?? this.dueDate,
      closingDate: closingDate ?? this.closingDate,
      totalAmount: totalAmount ?? this.totalAmount,
      minimumPayment: minimumPayment ?? this.minimumPayment,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<String>(dueDate.value);
    }
    if (closingDate.present) {
      map['closing_date'] = Variable<String>(closingDate.value);
    }
    if (totalAmount.present) {
      map['total_amount'] = Variable<double>(totalAmount.value);
    }
    if (minimumPayment.present) {
      map['minimum_payment'] = Variable<double>(minimumPayment.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BillsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('dueDate: $dueDate, ')
          ..write('closingDate: $closingDate, ')
          ..write('totalAmount: $totalAmount, ')
          ..write('minimumPayment: $minimumPayment, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UserMarksTable extends UserMarks with TableInfo<$UserMarksTable, UserMarkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserMarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ignoredMeta = const VerificationMeta('ignored');
  @override
  late final GeneratedColumn<bool> ignored = GeneratedColumn<bool>(
    'ignored',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("ignored" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, ignored, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_marks';
  @override
  VerificationContext validateIntegrity(Insertable<UserMarkRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(_keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('ignored')) {
      context.handle(_ignoredMeta, ignored.isAcceptableOrUnknown(data['ignored']!, _ignoredMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  UserMarkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserMarkRow(
      key: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      ignored: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}ignored'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $UserMarksTable createAlias(String alias) {
    return $UserMarksTable(attachedDatabase, alias);
  }
}

class UserMarkRow extends DataClass implements Insertable<UserMarkRow> {
  final String key;

  /// "Não contar" (#15).
  final bool ignored;
  final DateTime updatedAt;
  const UserMarkRow({required this.key, required this.ignored, required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['ignored'] = Variable<bool>(ignored);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  UserMarksCompanion toCompanion(bool nullToAbsent) {
    return UserMarksCompanion(key: Value(key), ignored: Value(ignored), updatedAt: Value(updatedAt));
  }

  factory UserMarkRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserMarkRow(
      key: serializer.fromJson<String>(json['key']),
      ignored: serializer.fromJson<bool>(json['ignored']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'ignored': serializer.toJson<bool>(ignored),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  UserMarkRow copyWith({String? key, bool? ignored, DateTime? updatedAt}) =>
      UserMarkRow(key: key ?? this.key, ignored: ignored ?? this.ignored, updatedAt: updatedAt ?? this.updatedAt);
  UserMarkRow copyWithCompanion(UserMarksCompanion data) {
    return UserMarkRow(
      key: data.key.present ? data.key.value : this.key,
      ignored: data.ignored.present ? data.ignored.value : this.ignored,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserMarkRow(')
          ..write('key: $key, ')
          ..write('ignored: $ignored, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, ignored, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserMarkRow &&
          other.key == this.key &&
          other.ignored == this.ignored &&
          other.updatedAt == this.updatedAt);
}

class UserMarksCompanion extends UpdateCompanion<UserMarkRow> {
  final Value<String> key;
  final Value<bool> ignored;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const UserMarksCompanion({
    this.key = const Value.absent(),
    this.ignored = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserMarksCompanion.insert({
    required String key,
    this.ignored = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       updatedAt = Value(updatedAt);
  static Insertable<UserMarkRow> custom({
    Expression<String>? key,
    Expression<bool>? ignored,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (ignored != null) 'ignored': ignored,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserMarksCompanion copyWith({
    Value<String>? key,
    Value<bool>? ignored,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return UserMarksCompanion(
      key: key ?? this.key,
      ignored: ignored ?? this.ignored,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (ignored.present) {
      map['ignored'] = Variable<bool>(ignored.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserMarksCompanion(')
          ..write('key: $key, ')
          ..write('ignored: $ignored, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecurringsTable extends Recurrings with TableInfo<$RecurringsTable, RecurringRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecurringsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _matchTextMeta = const VerificationMeta('matchText');
  @override
  late final GeneratedColumn<String> matchText = GeneratedColumn<String>(
    'match_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceTxIdMeta = const VerificationMeta('sourceTxId');
  @override
  late final GeneratedColumn<String> sourceTxId = GeneratedColumn<String>(
    'source_tx_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, amount, accountId, matchText, sourceTxId, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recurring';
  @override
  VerificationContext validateIntegrity(Insertable<RecurringRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(_amountMeta, amount.isAcceptableOrUnknown(data['amount']!, _amountMeta));
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta, accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('match_text')) {
      context.handle(_matchTextMeta, matchText.isAcceptableOrUnknown(data['match_text']!, _matchTextMeta));
    } else if (isInserting) {
      context.missing(_matchTextMeta);
    }
    if (data.containsKey('source_tx_id')) {
      context.handle(_sourceTxIdMeta, sourceTxId.isAcceptableOrUnknown(data['source_tx_id']!, _sourceTxIdMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecurringRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecurringRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      amount: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}amount'])!,
      accountId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}account_id'])!,
      matchText: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}match_text'])!,
      sourceTxId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source_tx_id']),
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $RecurringsTable createAlias(String alias) {
    return $RecurringsTable(attachedDatabase, alias);
  }
}

class RecurringRow extends DataClass implements Insertable<RecurringRow> {
  final int id;
  final String name;
  final double amount;
  final String accountId;

  /// Texto que reconhece a cobrança real na descrição (sem maiúsculas nem acentos).
  final String matchText;

  /// Transação que originou a recorrente (null: criada à mão ou por sugestão).
  final String? sourceTxId;
  final DateTime createdAt;
  const RecurringRow({
    required this.id,
    required this.name,
    required this.amount,
    required this.accountId,
    required this.matchText,
    this.sourceTxId,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['amount'] = Variable<double>(amount);
    map['account_id'] = Variable<String>(accountId);
    map['match_text'] = Variable<String>(matchText);
    if (!nullToAbsent || sourceTxId != null) {
      map['source_tx_id'] = Variable<String>(sourceTxId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  RecurringsCompanion toCompanion(bool nullToAbsent) {
    return RecurringsCompanion(
      id: Value(id),
      name: Value(name),
      amount: Value(amount),
      accountId: Value(accountId),
      matchText: Value(matchText),
      sourceTxId: sourceTxId == null && nullToAbsent ? const Value.absent() : Value(sourceTxId),
      createdAt: Value(createdAt),
    );
  }

  factory RecurringRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecurringRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      amount: serializer.fromJson<double>(json['amount']),
      accountId: serializer.fromJson<String>(json['accountId']),
      matchText: serializer.fromJson<String>(json['matchText']),
      sourceTxId: serializer.fromJson<String?>(json['sourceTxId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'amount': serializer.toJson<double>(amount),
      'accountId': serializer.toJson<String>(accountId),
      'matchText': serializer.toJson<String>(matchText),
      'sourceTxId': serializer.toJson<String?>(sourceTxId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  RecurringRow copyWith({
    int? id,
    String? name,
    double? amount,
    String? accountId,
    String? matchText,
    Value<String?> sourceTxId = const Value.absent(),
    DateTime? createdAt,
  }) => RecurringRow(
    id: id ?? this.id,
    name: name ?? this.name,
    amount: amount ?? this.amount,
    accountId: accountId ?? this.accountId,
    matchText: matchText ?? this.matchText,
    sourceTxId: sourceTxId.present ? sourceTxId.value : this.sourceTxId,
    createdAt: createdAt ?? this.createdAt,
  );
  RecurringRow copyWithCompanion(RecurringsCompanion data) {
    return RecurringRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      amount: data.amount.present ? data.amount.value : this.amount,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      matchText: data.matchText.present ? data.matchText.value : this.matchText,
      sourceTxId: data.sourceTxId.present ? data.sourceTxId.value : this.sourceTxId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecurringRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('amount: $amount, ')
          ..write('accountId: $accountId, ')
          ..write('matchText: $matchText, ')
          ..write('sourceTxId: $sourceTxId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, amount, accountId, matchText, sourceTxId, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecurringRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.amount == this.amount &&
          other.accountId == this.accountId &&
          other.matchText == this.matchText &&
          other.sourceTxId == this.sourceTxId &&
          other.createdAt == this.createdAt);
}

class RecurringsCompanion extends UpdateCompanion<RecurringRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<double> amount;
  final Value<String> accountId;
  final Value<String> matchText;
  final Value<String?> sourceTxId;
  final Value<DateTime> createdAt;
  const RecurringsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.amount = const Value.absent(),
    this.accountId = const Value.absent(),
    this.matchText = const Value.absent(),
    this.sourceTxId = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  RecurringsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required double amount,
    required String accountId,
    required String matchText,
    this.sourceTxId = const Value.absent(),
    required DateTime createdAt,
  }) : name = Value(name),
       amount = Value(amount),
       accountId = Value(accountId),
       matchText = Value(matchText),
       createdAt = Value(createdAt);
  static Insertable<RecurringRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<double>? amount,
    Expression<String>? accountId,
    Expression<String>? matchText,
    Expression<String>? sourceTxId,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (amount != null) 'amount': amount,
      if (accountId != null) 'account_id': accountId,
      if (matchText != null) 'match_text': matchText,
      if (sourceTxId != null) 'source_tx_id': sourceTxId,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  RecurringsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<double>? amount,
    Value<String>? accountId,
    Value<String>? matchText,
    Value<String?>? sourceTxId,
    Value<DateTime>? createdAt,
  }) {
    return RecurringsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      accountId: accountId ?? this.accountId,
      matchText: matchText ?? this.matchText,
      sourceTxId: sourceTxId ?? this.sourceTxId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (matchText.present) {
      map['match_text'] = Variable<String>(matchText.value);
    }
    if (sourceTxId.present) {
      map['source_tx_id'] = Variable<String>(sourceTxId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecurringsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('amount: $amount, ')
          ..write('accountId: $accountId, ')
          ..write('matchText: $matchText, ')
          ..write('sourceTxId: $sourceTxId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $BudgetLimitsTable extends BudgetLimits with TableInfo<$BudgetLimitsTable, BudgetLimitRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetLimitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _effectiveMonthMeta = const VerificationMeta('effectiveMonth');
  @override
  late final GeneratedColumn<String> effectiveMonth = GeneratedColumn<String>(
    'effective_month',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, category, amount, effectiveMonth, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budget_limits';
  @override
  VerificationContext validateIntegrity(Insertable<BudgetLimitRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('category')) {
      context.handle(_categoryMeta, category.isAcceptableOrUnknown(data['category']!, _categoryMeta));
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(_amountMeta, amount.isAcceptableOrUnknown(data['amount']!, _amountMeta));
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('effective_month')) {
      context.handle(
        _effectiveMonthMeta,
        effectiveMonth.isAcceptableOrUnknown(data['effective_month']!, _effectiveMonthMeta),
      );
    } else if (isInserting) {
      context.missing(_effectiveMonthMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BudgetLimitRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BudgetLimitRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      category: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}category'])!,
      amount: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}amount'])!,
      effectiveMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}effective_month'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $BudgetLimitsTable createAlias(String alias) {
    return $BudgetLimitsTable(attachedDatabase, alias);
  }
}

class BudgetLimitRow extends DataClass implements Insertable<BudgetLimitRow> {
  final int id;

  /// Categoria em português (`categoryPt`); sem categoria → "Outros".
  final String category;
  final double amount;

  /// 'YYYY-MM'.
  final String effectiveMonth;
  final DateTime createdAt;
  const BudgetLimitRow({
    required this.id,
    required this.category,
    required this.amount,
    required this.effectiveMonth,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['category'] = Variable<String>(category);
    map['amount'] = Variable<double>(amount);
    map['effective_month'] = Variable<String>(effectiveMonth);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  BudgetLimitsCompanion toCompanion(bool nullToAbsent) {
    return BudgetLimitsCompanion(
      id: Value(id),
      category: Value(category),
      amount: Value(amount),
      effectiveMonth: Value(effectiveMonth),
      createdAt: Value(createdAt),
    );
  }

  factory BudgetLimitRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BudgetLimitRow(
      id: serializer.fromJson<int>(json['id']),
      category: serializer.fromJson<String>(json['category']),
      amount: serializer.fromJson<double>(json['amount']),
      effectiveMonth: serializer.fromJson<String>(json['effectiveMonth']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'category': serializer.toJson<String>(category),
      'amount': serializer.toJson<double>(amount),
      'effectiveMonth': serializer.toJson<String>(effectiveMonth),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  BudgetLimitRow copyWith({int? id, String? category, double? amount, String? effectiveMonth, DateTime? createdAt}) =>
      BudgetLimitRow(
        id: id ?? this.id,
        category: category ?? this.category,
        amount: amount ?? this.amount,
        effectiveMonth: effectiveMonth ?? this.effectiveMonth,
        createdAt: createdAt ?? this.createdAt,
      );
  BudgetLimitRow copyWithCompanion(BudgetLimitsCompanion data) {
    return BudgetLimitRow(
      id: data.id.present ? data.id.value : this.id,
      category: data.category.present ? data.category.value : this.category,
      amount: data.amount.present ? data.amount.value : this.amount,
      effectiveMonth: data.effectiveMonth.present ? data.effectiveMonth.value : this.effectiveMonth,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BudgetLimitRow(')
          ..write('id: $id, ')
          ..write('category: $category, ')
          ..write('amount: $amount, ')
          ..write('effectiveMonth: $effectiveMonth, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, category, amount, effectiveMonth, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BudgetLimitRow &&
          other.id == this.id &&
          other.category == this.category &&
          other.amount == this.amount &&
          other.effectiveMonth == this.effectiveMonth &&
          other.createdAt == this.createdAt);
}

class BudgetLimitsCompanion extends UpdateCompanion<BudgetLimitRow> {
  final Value<int> id;
  final Value<String> category;
  final Value<double> amount;
  final Value<String> effectiveMonth;
  final Value<DateTime> createdAt;
  const BudgetLimitsCompanion({
    this.id = const Value.absent(),
    this.category = const Value.absent(),
    this.amount = const Value.absent(),
    this.effectiveMonth = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  BudgetLimitsCompanion.insert({
    this.id = const Value.absent(),
    required String category,
    required double amount,
    required String effectiveMonth,
    required DateTime createdAt,
  }) : category = Value(category),
       amount = Value(amount),
       effectiveMonth = Value(effectiveMonth),
       createdAt = Value(createdAt);
  static Insertable<BudgetLimitRow> custom({
    Expression<int>? id,
    Expression<String>? category,
    Expression<double>? amount,
    Expression<String>? effectiveMonth,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (category != null) 'category': category,
      if (amount != null) 'amount': amount,
      if (effectiveMonth != null) 'effective_month': effectiveMonth,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  BudgetLimitsCompanion copyWith({
    Value<int>? id,
    Value<String>? category,
    Value<double>? amount,
    Value<String>? effectiveMonth,
    Value<DateTime>? createdAt,
  }) {
    return BudgetLimitsCompanion(
      id: id ?? this.id,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      effectiveMonth: effectiveMonth ?? this.effectiveMonth,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (effectiveMonth.present) {
      map['effective_month'] = Variable<String>(effectiveMonth.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetLimitsCompanion(')
          ..write('id: $id, ')
          ..write('category: $category, ')
          ..write('amount: $amount, ')
          ..write('effectiveMonth: $effectiveMonth, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $SyncLogTable extends SyncLog with TableInfo<$SyncLogTable, SyncLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncLogTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _finishedAtMeta = const VerificationMeta('finishedAt');
  @override
  late final GeneratedColumn<DateTime> finishedAt = GeneratedColumn<DateTime>(
    'finished_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transactionsMeta = const VerificationMeta('transactions');
  @override
  late final GeneratedColumn<int> transactions = GeneratedColumn<int>(
    'transactions',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _accountsMeta = const VerificationMeta('accounts');
  @override
  late final GeneratedColumn<int> accounts = GeneratedColumn<int>(
    'accounts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _errorsMeta = const VerificationMeta('errors');
  @override
  late final GeneratedColumn<String> errors = GeneratedColumn<String>(
    'errors',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _itemsMeta = const VerificationMeta('items');
  @override
  late final GeneratedColumn<String> items = GeneratedColumn<String>(
    'items',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, startedAt, finishedAt, status, transactions, accounts, errors, items];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_log';
  @override
  VerificationContext validateIntegrity(Insertable<SyncLogRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('started_at')) {
      context.handle(_startedAtMeta, startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta));
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('finished_at')) {
      context.handle(_finishedAtMeta, finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta));
    } else if (isInserting) {
      context.missing(_finishedAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('transactions')) {
      context.handle(_transactionsMeta, transactions.isAcceptableOrUnknown(data['transactions']!, _transactionsMeta));
    }
    if (data.containsKey('accounts')) {
      context.handle(_accountsMeta, accounts.isAcceptableOrUnknown(data['accounts']!, _accountsMeta));
    }
    if (data.containsKey('errors')) {
      context.handle(_errorsMeta, errors.isAcceptableOrUnknown(data['errors']!, _errorsMeta));
    }
    if (data.containsKey('items')) {
      context.handle(_itemsMeta, items.isAcceptableOrUnknown(data['items']!, _itemsMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncLogRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      startedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}started_at'])!,
      finishedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}finished_at'])!,
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      transactions: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}transactions'])!,
      accounts: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}accounts'])!,
      errors: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}errors'])!,
      items: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}items'])!,
    );
  }

  @override
  $SyncLogTable createAlias(String alias) {
    return $SyncLogTable(attachedDatabase, alias);
  }
}

class SyncLogRow extends DataClass implements Insertable<SyncLogRow> {
  final int id;
  final DateTime startedAt;
  final DateTime finishedAt;

  /// ok, partial ou error.
  final String status;
  final int transactions;
  final int accounts;

  /// Um aviso/erro por linha.
  final String errors;

  /// JSON por itemId: status, lastUpdatedAt, connector, label, accounts.
  final String items;
  const SyncLogRow({
    required this.id,
    required this.startedAt,
    required this.finishedAt,
    required this.status,
    required this.transactions,
    required this.accounts,
    required this.errors,
    required this.items,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['started_at'] = Variable<DateTime>(startedAt);
    map['finished_at'] = Variable<DateTime>(finishedAt);
    map['status'] = Variable<String>(status);
    map['transactions'] = Variable<int>(transactions);
    map['accounts'] = Variable<int>(accounts);
    map['errors'] = Variable<String>(errors);
    map['items'] = Variable<String>(items);
    return map;
  }

  SyncLogCompanion toCompanion(bool nullToAbsent) {
    return SyncLogCompanion(
      id: Value(id),
      startedAt: Value(startedAt),
      finishedAt: Value(finishedAt),
      status: Value(status),
      transactions: Value(transactions),
      accounts: Value(accounts),
      errors: Value(errors),
      items: Value(items),
    );
  }

  factory SyncLogRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncLogRow(
      id: serializer.fromJson<int>(json['id']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      finishedAt: serializer.fromJson<DateTime>(json['finishedAt']),
      status: serializer.fromJson<String>(json['status']),
      transactions: serializer.fromJson<int>(json['transactions']),
      accounts: serializer.fromJson<int>(json['accounts']),
      errors: serializer.fromJson<String>(json['errors']),
      items: serializer.fromJson<String>(json['items']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'finishedAt': serializer.toJson<DateTime>(finishedAt),
      'status': serializer.toJson<String>(status),
      'transactions': serializer.toJson<int>(transactions),
      'accounts': serializer.toJson<int>(accounts),
      'errors': serializer.toJson<String>(errors),
      'items': serializer.toJson<String>(items),
    };
  }

  SyncLogRow copyWith({
    int? id,
    DateTime? startedAt,
    DateTime? finishedAt,
    String? status,
    int? transactions,
    int? accounts,
    String? errors,
    String? items,
  }) => SyncLogRow(
    id: id ?? this.id,
    startedAt: startedAt ?? this.startedAt,
    finishedAt: finishedAt ?? this.finishedAt,
    status: status ?? this.status,
    transactions: transactions ?? this.transactions,
    accounts: accounts ?? this.accounts,
    errors: errors ?? this.errors,
    items: items ?? this.items,
  );
  SyncLogRow copyWithCompanion(SyncLogCompanion data) {
    return SyncLogRow(
      id: data.id.present ? data.id.value : this.id,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      finishedAt: data.finishedAt.present ? data.finishedAt.value : this.finishedAt,
      status: data.status.present ? data.status.value : this.status,
      transactions: data.transactions.present ? data.transactions.value : this.transactions,
      accounts: data.accounts.present ? data.accounts.value : this.accounts,
      errors: data.errors.present ? data.errors.value : this.errors,
      items: data.items.present ? data.items.value : this.items,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncLogRow(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('status: $status, ')
          ..write('transactions: $transactions, ')
          ..write('accounts: $accounts, ')
          ..write('errors: $errors, ')
          ..write('items: $items')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, startedAt, finishedAt, status, transactions, accounts, errors, items);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncLogRow &&
          other.id == this.id &&
          other.startedAt == this.startedAt &&
          other.finishedAt == this.finishedAt &&
          other.status == this.status &&
          other.transactions == this.transactions &&
          other.accounts == this.accounts &&
          other.errors == this.errors &&
          other.items == this.items);
}

class SyncLogCompanion extends UpdateCompanion<SyncLogRow> {
  final Value<int> id;
  final Value<DateTime> startedAt;
  final Value<DateTime> finishedAt;
  final Value<String> status;
  final Value<int> transactions;
  final Value<int> accounts;
  final Value<String> errors;
  final Value<String> items;
  const SyncLogCompanion({
    this.id = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.status = const Value.absent(),
    this.transactions = const Value.absent(),
    this.accounts = const Value.absent(),
    this.errors = const Value.absent(),
    this.items = const Value.absent(),
  });
  SyncLogCompanion.insert({
    this.id = const Value.absent(),
    required DateTime startedAt,
    required DateTime finishedAt,
    required String status,
    this.transactions = const Value.absent(),
    this.accounts = const Value.absent(),
    this.errors = const Value.absent(),
    this.items = const Value.absent(),
  }) : startedAt = Value(startedAt),
       finishedAt = Value(finishedAt),
       status = Value(status);
  static Insertable<SyncLogRow> custom({
    Expression<int>? id,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? finishedAt,
    Expression<String>? status,
    Expression<int>? transactions,
    Expression<int>? accounts,
    Expression<String>? errors,
    Expression<String>? items,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startedAt != null) 'started_at': startedAt,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (status != null) 'status': status,
      if (transactions != null) 'transactions': transactions,
      if (accounts != null) 'accounts': accounts,
      if (errors != null) 'errors': errors,
      if (items != null) 'items': items,
    });
  }

  SyncLogCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? startedAt,
    Value<DateTime>? finishedAt,
    Value<String>? status,
    Value<int>? transactions,
    Value<int>? accounts,
    Value<String>? errors,
    Value<String>? items,
  }) {
    return SyncLogCompanion(
      id: id ?? this.id,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      status: status ?? this.status,
      transactions: transactions ?? this.transactions,
      accounts: accounts ?? this.accounts,
      errors: errors ?? this.errors,
      items: items ?? this.items,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<DateTime>(finishedAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (transactions.present) {
      map['transactions'] = Variable<int>(transactions.value);
    }
    if (accounts.present) {
      map['accounts'] = Variable<int>(accounts.value);
    }
    if (errors.present) {
      map['errors'] = Variable<String>(errors.value);
    }
    if (items.present) {
      map['items'] = Variable<String>(items.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncLogCompanion(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('status: $status, ')
          ..write('transactions: $transactions, ')
          ..write('accounts: $accounts, ')
          ..write('errors: $errors, ')
          ..write('items: $items')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings with TableInfo<$SettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(Insertable<SettingRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(_keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(_valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String value;
  const SettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(key: Value(key), value: Value(value));
  }

  factory SettingRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(key: serializer.fromJson<String>(json['key']), value: serializer.fromJson<String>(json['value']));
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'key': serializer.toJson<String>(key), 'value': serializer.toJson<String>(value)};
  }

  SettingRow copyWith({String? key, String? value}) => SettingRow(key: key ?? this.key, value: value ?? this.value);
  SettingRow copyWithCompanion(SettingsCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is SettingRow && other.key == this.key && other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({required String key, required String value, this.rowid = const Value.absent()})
    : key = Value(key),
      value = Value(value);
  static Insertable<SettingRow> custom({Expression<String>? key, Expression<String>? value, Expression<int>? rowid}) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return SettingsCompanion(key: key ?? this.key, value: value ?? this.value, rowid: rowid ?? this.rowid);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $TransactionsTable transactions = $TransactionsTable(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $BillsTable bills = $BillsTable(this);
  late final $UserMarksTable userMarks = $UserMarksTable(this);
  late final $RecurringsTable recurrings = $RecurringsTable(this);
  late final $BudgetLimitsTable budgetLimits = $BudgetLimitsTable(this);
  late final $SyncLogTable syncLog = $SyncLogTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    transactions,
    accounts,
    bills,
    userMarks,
    recurrings,
    budgetLimits,
    syncLog,
    settings,
  ];
}

typedef $$TransactionsTableCreateCompanionBuilder = TransactionsCompanion Function({
  required String id,
  required String accountId,
  required String accountType,
  required String dateIso,
  required double amount,
  Value<String> description,
  Value<String> status,
  Value<String> pluggyCategory,
  Value<String> paymentType,
  Value<String> billMonth,
  Value<int?> installmentNumber,
  Value<int?> totalInstallments,
  Value<String> purchaseDate,
  Value<String> counterparty,
  Value<int> rowid,
});
typedef $$TransactionsTableUpdateCompanionBuilder = TransactionsCompanion Function({
  Value<String> id,
  Value<String> accountId,
  Value<String> accountType,
  Value<String> dateIso,
  Value<double> amount,
  Value<String> description,
  Value<String> status,
  Value<String> pluggyCategory,
  Value<String> paymentType,
  Value<String> billMonth,
  Value<int?> installmentNumber,
  Value<int?> totalInstallments,
  Value<String> purchaseDate,
  Value<String> counterparty,
  Value<int> rowid,
});

class $$TransactionsTableFilterComposer extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accountType =>
      $composableBuilder(column: $table.accountType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dateIso =>
      $composableBuilder(column: $table.dateIso, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get pluggyCategory =>
      $composableBuilder(column: $table.pluggyCategory, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get paymentType =>
      $composableBuilder(column: $table.paymentType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get billMonth =>
      $composableBuilder(column: $table.billMonth, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get installmentNumber =>
      $composableBuilder(column: $table.installmentNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalInstallments =>
      $composableBuilder(column: $table.totalInstallments, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get purchaseDate =>
      $composableBuilder(column: $table.purchaseDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get counterparty =>
      $composableBuilder(column: $table.counterparty, builder: (column) => ColumnFilters(column));
}

class $$TransactionsTableOrderingComposer extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accountType =>
      $composableBuilder(column: $table.accountType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dateIso =>
      $composableBuilder(column: $table.dateIso, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get pluggyCategory =>
      $composableBuilder(column: $table.pluggyCategory, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get paymentType =>
      $composableBuilder(column: $table.paymentType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get billMonth =>
      $composableBuilder(column: $table.billMonth, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get installmentNumber =>
      $composableBuilder(column: $table.installmentNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalInstallments =>
      $composableBuilder(column: $table.totalInstallments, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get purchaseDate =>
      $composableBuilder(column: $table.purchaseDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get counterparty =>
      $composableBuilder(column: $table.counterparty, builder: (column) => ColumnOrderings(column));
}

class $$TransactionsTableAnnotationComposer extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get accountId => $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get accountType =>
      $composableBuilder(column: $table.accountType, builder: (column) => column);

  GeneratedColumn<String> get dateIso => $composableBuilder(column: $table.dateIso, builder: (column) => column);

  GeneratedColumn<double> get amount => $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get status => $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get pluggyCategory =>
      $composableBuilder(column: $table.pluggyCategory, builder: (column) => column);

  GeneratedColumn<String> get paymentType =>
      $composableBuilder(column: $table.paymentType, builder: (column) => column);

  GeneratedColumn<String> get billMonth => $composableBuilder(column: $table.billMonth, builder: (column) => column);

  GeneratedColumn<int> get installmentNumber =>
      $composableBuilder(column: $table.installmentNumber, builder: (column) => column);

  GeneratedColumn<int> get totalInstallments =>
      $composableBuilder(column: $table.totalInstallments, builder: (column) => column);

  GeneratedColumn<String> get purchaseDate =>
      $composableBuilder(column: $table.purchaseDate, builder: (column) => column);

  GeneratedColumn<String> get counterparty =>
      $composableBuilder(column: $table.counterparty, builder: (column) => column);
}

class $$TransactionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionsTable,
          TxRow,
          $$TransactionsTableFilterComposer,
          $$TransactionsTableOrderingComposer,
          $$TransactionsTableAnnotationComposer,
          $$TransactionsTableCreateCompanionBuilder,
          $$TransactionsTableUpdateCompanionBuilder,
          (TxRow, BaseReferences<_$AppDatabase, $TransactionsTable, TxRow>),
          TxRow,
          PrefetchHooks Function()
        > {
  $$TransactionsTableTableManager(_$AppDatabase db, $TransactionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$TransactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$TransactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$TransactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> accountType = const Value.absent(),
                Value<String> dateIso = const Value.absent(),
                Value<double> amount = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> pluggyCategory = const Value.absent(),
                Value<String> paymentType = const Value.absent(),
                Value<String> billMonth = const Value.absent(),
                Value<int?> installmentNumber = const Value.absent(),
                Value<int?> totalInstallments = const Value.absent(),
                Value<String> purchaseDate = const Value.absent(),
                Value<String> counterparty = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionsCompanion(
                id: id,
                accountId: accountId,
                accountType: accountType,
                dateIso: dateIso,
                amount: amount,
                description: description,
                status: status,
                pluggyCategory: pluggyCategory,
                paymentType: paymentType,
                billMonth: billMonth,
                installmentNumber: installmentNumber,
                totalInstallments: totalInstallments,
                purchaseDate: purchaseDate,
                counterparty: counterparty,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String accountId,
                required String accountType,
                required String dateIso,
                required double amount,
                Value<String> description = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> pluggyCategory = const Value.absent(),
                Value<String> paymentType = const Value.absent(),
                Value<String> billMonth = const Value.absent(),
                Value<int?> installmentNumber = const Value.absent(),
                Value<int?> totalInstallments = const Value.absent(),
                Value<String> purchaseDate = const Value.absent(),
                Value<String> counterparty = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionsCompanion.insert(
                id: id,
                accountId: accountId,
                accountType: accountType,
                dateIso: dateIso,
                amount: amount,
                description: description,
                status: status,
                pluggyCategory: pluggyCategory,
                paymentType: paymentType,
                billMonth: billMonth,
                installmentNumber: installmentNumber,
                totalInstallments: totalInstallments,
                purchaseDate: purchaseDate,
                counterparty: counterparty,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TransactionsTable, TxRow>(table),
                  BaseReferences<_$AppDatabase, $TransactionsTable, TxRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionsTable,
      TxRow,
      $$TransactionsTableFilterComposer,
      $$TransactionsTableOrderingComposer,
      $$TransactionsTableAnnotationComposer,
      $$TransactionsTableCreateCompanionBuilder,
      $$TransactionsTableUpdateCompanionBuilder,
      (TxRow, BaseReferences<_$AppDatabase, $TransactionsTable, TxRow>),
      TxRow,
      PrefetchHooks Function()
    >;
typedef $$AccountsTableCreateCompanionBuilder = AccountsCompanion Function({
  required String id,
  required String itemId,
  Value<String> name,
  required String type,
  Value<String> subtype,
  Value<double> balance,
  Value<double?> creditLimit,
  Value<double?> availableCredit,
  Value<String> balanceDueDate,
  Value<int> rowid,
});
typedef $$AccountsTableUpdateCompanionBuilder = AccountsCompanion Function({
  Value<String> id,
  Value<String> itemId,
  Value<String> name,
  Value<String> type,
  Value<String> subtype,
  Value<double> balance,
  Value<double?> creditLimit,
  Value<double?> availableCredit,
  Value<String> balanceDueDate,
  Value<int> rowid,
});

class $$AccountsTableFilterComposer extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type => $composableBuilder(column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get subtype =>
      $composableBuilder(column: $table.subtype, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get balance =>
      $composableBuilder(column: $table.balance, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get creditLimit =>
      $composableBuilder(column: $table.creditLimit, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get availableCredit =>
      $composableBuilder(column: $table.availableCredit, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get balanceDueDate =>
      $composableBuilder(column: $table.balanceDueDate, builder: (column) => ColumnFilters(column));
}

class $$AccountsTableOrderingComposer extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get subtype =>
      $composableBuilder(column: $table.subtype, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get balance =>
      $composableBuilder(column: $table.balance, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get creditLimit =>
      $composableBuilder(column: $table.creditLimit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get availableCredit =>
      $composableBuilder(column: $table.availableCredit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get balanceDueDate =>
      $composableBuilder(column: $table.balanceDueDate, builder: (column) => ColumnOrderings(column));
}

class $$AccountsTableAnnotationComposer extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get itemId => $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get type => $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get subtype => $composableBuilder(column: $table.subtype, builder: (column) => column);

  GeneratedColumn<double> get balance => $composableBuilder(column: $table.balance, builder: (column) => column);

  GeneratedColumn<double> get creditLimit =>
      $composableBuilder(column: $table.creditLimit, builder: (column) => column);

  GeneratedColumn<double> get availableCredit =>
      $composableBuilder(column: $table.availableCredit, builder: (column) => column);

  GeneratedColumn<String> get balanceDueDate =>
      $composableBuilder(column: $table.balanceDueDate, builder: (column) => column);
}

class $$AccountsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AccountsTable,
          AccountRow,
          $$AccountsTableFilterComposer,
          $$AccountsTableOrderingComposer,
          $$AccountsTableAnnotationComposer,
          $$AccountsTableCreateCompanionBuilder,
          $$AccountsTableUpdateCompanionBuilder,
          (AccountRow, BaseReferences<_$AppDatabase, $AccountsTable, AccountRow>),
          AccountRow,
          PrefetchHooks Function()
        > {
  $$AccountsTableTableManager(_$AppDatabase db, $AccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> subtype = const Value.absent(),
                Value<double> balance = const Value.absent(),
                Value<double?> creditLimit = const Value.absent(),
                Value<double?> availableCredit = const Value.absent(),
                Value<String> balanceDueDate = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion(
                id: id,
                itemId: itemId,
                name: name,
                type: type,
                subtype: subtype,
                balance: balance,
                creditLimit: creditLimit,
                availableCredit: availableCredit,
                balanceDueDate: balanceDueDate,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String itemId,
                Value<String> name = const Value.absent(),
                required String type,
                Value<String> subtype = const Value.absent(),
                Value<double> balance = const Value.absent(),
                Value<double?> creditLimit = const Value.absent(),
                Value<double?> availableCredit = const Value.absent(),
                Value<String> balanceDueDate = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion.insert(
                id: id,
                itemId: itemId,
                name: name,
                type: type,
                subtype: subtype,
                balance: balance,
                creditLimit: creditLimit,
                availableCredit: availableCredit,
                balanceDueDate: balanceDueDate,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AccountsTable, AccountRow>(table),
                  BaseReferences<_$AppDatabase, $AccountsTable, AccountRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AccountsTable,
      AccountRow,
      $$AccountsTableFilterComposer,
      $$AccountsTableOrderingComposer,
      $$AccountsTableAnnotationComposer,
      $$AccountsTableCreateCompanionBuilder,
      $$AccountsTableUpdateCompanionBuilder,
      (AccountRow, BaseReferences<_$AppDatabase, $AccountsTable, AccountRow>),
      AccountRow,
      PrefetchHooks Function()
    >;
typedef $$BillsTableCreateCompanionBuilder = BillsCompanion Function({
  required String id,
  required String accountId,
  required String dueDate,
  required String closingDate,
  Value<double> totalAmount,
  Value<double> minimumPayment,
  Value<int> rowid,
});
typedef $$BillsTableUpdateCompanionBuilder = BillsCompanion Function({
  Value<String> id,
  Value<String> accountId,
  Value<String> dueDate,
  Value<String> closingDate,
  Value<double> totalAmount,
  Value<double> minimumPayment,
  Value<int> rowid,
});

class $$BillsTableFilterComposer extends Composer<_$AppDatabase, $BillsTable> {
  $$BillsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get closingDate =>
      $composableBuilder(column: $table.closingDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get totalAmount =>
      $composableBuilder(column: $table.totalAmount, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get minimumPayment =>
      $composableBuilder(column: $table.minimumPayment, builder: (column) => ColumnFilters(column));
}

class $$BillsTableOrderingComposer extends Composer<_$AppDatabase, $BillsTable> {
  $$BillsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get closingDate =>
      $composableBuilder(column: $table.closingDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get totalAmount =>
      $composableBuilder(column: $table.totalAmount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get minimumPayment =>
      $composableBuilder(column: $table.minimumPayment, builder: (column) => ColumnOrderings(column));
}

class $$BillsTableAnnotationComposer extends Composer<_$AppDatabase, $BillsTable> {
  $$BillsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get accountId => $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get dueDate => $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<String> get closingDate =>
      $composableBuilder(column: $table.closingDate, builder: (column) => column);

  GeneratedColumn<double> get totalAmount =>
      $composableBuilder(column: $table.totalAmount, builder: (column) => column);

  GeneratedColumn<double> get minimumPayment =>
      $composableBuilder(column: $table.minimumPayment, builder: (column) => column);
}

class $$BillsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BillsTable,
          BillRow,
          $$BillsTableFilterComposer,
          $$BillsTableOrderingComposer,
          $$BillsTableAnnotationComposer,
          $$BillsTableCreateCompanionBuilder,
          $$BillsTableUpdateCompanionBuilder,
          (BillRow, BaseReferences<_$AppDatabase, $BillsTable, BillRow>),
          BillRow,
          PrefetchHooks Function()
        > {
  $$BillsTableTableManager(_$AppDatabase db, $BillsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BillsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BillsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BillsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> dueDate = const Value.absent(),
                Value<String> closingDate = const Value.absent(),
                Value<double> totalAmount = const Value.absent(),
                Value<double> minimumPayment = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BillsCompanion(
                id: id,
                accountId: accountId,
                dueDate: dueDate,
                closingDate: closingDate,
                totalAmount: totalAmount,
                minimumPayment: minimumPayment,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String accountId,
                required String dueDate,
                required String closingDate,
                Value<double> totalAmount = const Value.absent(),
                Value<double> minimumPayment = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BillsCompanion.insert(
                id: id,
                accountId: accountId,
                dueDate: dueDate,
                closingDate: closingDate,
                totalAmount: totalAmount,
                minimumPayment: minimumPayment,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BillsTable, BillRow>(table),
                  BaseReferences<_$AppDatabase, $BillsTable, BillRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BillsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BillsTable,
      BillRow,
      $$BillsTableFilterComposer,
      $$BillsTableOrderingComposer,
      $$BillsTableAnnotationComposer,
      $$BillsTableCreateCompanionBuilder,
      $$BillsTableUpdateCompanionBuilder,
      (BillRow, BaseReferences<_$AppDatabase, $BillsTable, BillRow>),
      BillRow,
      PrefetchHooks Function()
    >;
typedef $$UserMarksTableCreateCompanionBuilder = UserMarksCompanion Function({
  required String key,
  Value<bool> ignored,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$UserMarksTableUpdateCompanionBuilder = UserMarksCompanion Function({
  Value<String> key,
  Value<bool> ignored,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$UserMarksTableFilterComposer extends Composer<_$AppDatabase, $UserMarksTable> {
  $$UserMarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get ignored =>
      $composableBuilder(column: $table.ignored, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$UserMarksTableOrderingComposer extends Composer<_$AppDatabase, $UserMarksTable> {
  $$UserMarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get ignored =>
      $composableBuilder(column: $table.ignored, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$UserMarksTableAnnotationComposer extends Composer<_$AppDatabase, $UserMarksTable> {
  $$UserMarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key => $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<bool> get ignored => $composableBuilder(column: $table.ignored, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$UserMarksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserMarksTable,
          UserMarkRow,
          $$UserMarksTableFilterComposer,
          $$UserMarksTableOrderingComposer,
          $$UserMarksTableAnnotationComposer,
          $$UserMarksTableCreateCompanionBuilder,
          $$UserMarksTableUpdateCompanionBuilder,
          (UserMarkRow, BaseReferences<_$AppDatabase, $UserMarksTable, UserMarkRow>),
          UserMarkRow,
          PrefetchHooks Function()
        > {
  $$UserMarksTableTableManager(_$AppDatabase db, $UserMarksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$UserMarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$UserMarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$UserMarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<bool> ignored = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => UserMarksCompanion(key: key, ignored: ignored, updatedAt: updatedAt, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            Value<bool> ignored = const Value.absent(),
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) => UserMarksCompanion.insert(key: key, ignored: ignored, updatedAt: updatedAt, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserMarksTable, UserMarkRow>(table),
                  BaseReferences<_$AppDatabase, $UserMarksTable, UserMarkRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UserMarksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserMarksTable,
      UserMarkRow,
      $$UserMarksTableFilterComposer,
      $$UserMarksTableOrderingComposer,
      $$UserMarksTableAnnotationComposer,
      $$UserMarksTableCreateCompanionBuilder,
      $$UserMarksTableUpdateCompanionBuilder,
      (UserMarkRow, BaseReferences<_$AppDatabase, $UserMarksTable, UserMarkRow>),
      UserMarkRow,
      PrefetchHooks Function()
    >;
typedef $$RecurringsTableCreateCompanionBuilder = RecurringsCompanion Function({
  Value<int> id,
  required String name,
  required double amount,
  required String accountId,
  required String matchText,
  Value<String?> sourceTxId,
  required DateTime createdAt,
});
typedef $$RecurringsTableUpdateCompanionBuilder = RecurringsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<double> amount,
  Value<String> accountId,
  Value<String> matchText,
  Value<String?> sourceTxId,
  Value<DateTime> createdAt,
});

class $$RecurringsTableFilterComposer extends Composer<_$AppDatabase, $RecurringsTable> {
  $$RecurringsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get matchText =>
      $composableBuilder(column: $table.matchText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sourceTxId =>
      $composableBuilder(column: $table.sourceTxId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$RecurringsTableOrderingComposer extends Composer<_$AppDatabase, $RecurringsTable> {
  $$RecurringsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get matchText =>
      $composableBuilder(column: $table.matchText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sourceTxId =>
      $composableBuilder(column: $table.sourceTxId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$RecurringsTableAnnotationComposer extends Composer<_$AppDatabase, $RecurringsTable> {
  $$RecurringsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<double> get amount => $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get accountId => $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get matchText => $composableBuilder(column: $table.matchText, builder: (column) => column);

  GeneratedColumn<String> get sourceTxId => $composableBuilder(column: $table.sourceTxId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$RecurringsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RecurringsTable,
          RecurringRow,
          $$RecurringsTableFilterComposer,
          $$RecurringsTableOrderingComposer,
          $$RecurringsTableAnnotationComposer,
          $$RecurringsTableCreateCompanionBuilder,
          $$RecurringsTableUpdateCompanionBuilder,
          (RecurringRow, BaseReferences<_$AppDatabase, $RecurringsTable, RecurringRow>),
          RecurringRow,
          PrefetchHooks Function()
        > {
  $$RecurringsTableTableManager(_$AppDatabase db, $RecurringsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$RecurringsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$RecurringsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$RecurringsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<double> amount = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> matchText = const Value.absent(),
                Value<String?> sourceTxId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => RecurringsCompanion(
                id: id,
                name: name,
                amount: amount,
                accountId: accountId,
                matchText: matchText,
                sourceTxId: sourceTxId,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required double amount,
                required String accountId,
                required String matchText,
                Value<String?> sourceTxId = const Value.absent(),
                required DateTime createdAt,
              }) => RecurringsCompanion.insert(
                id: id,
                name: name,
                amount: amount,
                accountId: accountId,
                matchText: matchText,
                sourceTxId: sourceTxId,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RecurringsTable, RecurringRow>(table),
                  BaseReferences<_$AppDatabase, $RecurringsTable, RecurringRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RecurringsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RecurringsTable,
      RecurringRow,
      $$RecurringsTableFilterComposer,
      $$RecurringsTableOrderingComposer,
      $$RecurringsTableAnnotationComposer,
      $$RecurringsTableCreateCompanionBuilder,
      $$RecurringsTableUpdateCompanionBuilder,
      (RecurringRow, BaseReferences<_$AppDatabase, $RecurringsTable, RecurringRow>),
      RecurringRow,
      PrefetchHooks Function()
    >;
typedef $$BudgetLimitsTableCreateCompanionBuilder = BudgetLimitsCompanion Function({
  Value<int> id,
  required String category,
  required double amount,
  required String effectiveMonth,
  required DateTime createdAt,
});
typedef $$BudgetLimitsTableUpdateCompanionBuilder = BudgetLimitsCompanion Function({
  Value<int> id,
  Value<String> category,
  Value<double> amount,
  Value<String> effectiveMonth,
  Value<DateTime> createdAt,
});

class $$BudgetLimitsTableFilterComposer extends Composer<_$AppDatabase, $BudgetLimitsTable> {
  $$BudgetLimitsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get effectiveMonth =>
      $composableBuilder(column: $table.effectiveMonth, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$BudgetLimitsTableOrderingComposer extends Composer<_$AppDatabase, $BudgetLimitsTable> {
  $$BudgetLimitsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get effectiveMonth =>
      $composableBuilder(column: $table.effectiveMonth, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$BudgetLimitsTableAnnotationComposer extends Composer<_$AppDatabase, $BudgetLimitsTable> {
  $$BudgetLimitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get category => $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<double> get amount => $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get effectiveMonth =>
      $composableBuilder(column: $table.effectiveMonth, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$BudgetLimitsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BudgetLimitsTable,
          BudgetLimitRow,
          $$BudgetLimitsTableFilterComposer,
          $$BudgetLimitsTableOrderingComposer,
          $$BudgetLimitsTableAnnotationComposer,
          $$BudgetLimitsTableCreateCompanionBuilder,
          $$BudgetLimitsTableUpdateCompanionBuilder,
          (BudgetLimitRow, BaseReferences<_$AppDatabase, $BudgetLimitsTable, BudgetLimitRow>),
          BudgetLimitRow,
          PrefetchHooks Function()
        > {
  $$BudgetLimitsTableTableManager(_$AppDatabase db, $BudgetLimitsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BudgetLimitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BudgetLimitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BudgetLimitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<double> amount = const Value.absent(),
                Value<String> effectiveMonth = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => BudgetLimitsCompanion(
                id: id,
                category: category,
                amount: amount,
                effectiveMonth: effectiveMonth,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String category,
                required double amount,
                required String effectiveMonth,
                required DateTime createdAt,
              }) => BudgetLimitsCompanion.insert(
                id: id,
                category: category,
                amount: amount,
                effectiveMonth: effectiveMonth,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BudgetLimitsTable, BudgetLimitRow>(table),
                  BaseReferences<_$AppDatabase, $BudgetLimitsTable, BudgetLimitRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BudgetLimitsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BudgetLimitsTable,
      BudgetLimitRow,
      $$BudgetLimitsTableFilterComposer,
      $$BudgetLimitsTableOrderingComposer,
      $$BudgetLimitsTableAnnotationComposer,
      $$BudgetLimitsTableCreateCompanionBuilder,
      $$BudgetLimitsTableUpdateCompanionBuilder,
      (BudgetLimitRow, BaseReferences<_$AppDatabase, $BudgetLimitsTable, BudgetLimitRow>),
      BudgetLimitRow,
      PrefetchHooks Function()
    >;
typedef $$SyncLogTableCreateCompanionBuilder = SyncLogCompanion Function({
  Value<int> id,
  required DateTime startedAt,
  required DateTime finishedAt,
  required String status,
  Value<int> transactions,
  Value<int> accounts,
  Value<String> errors,
  Value<String> items,
});
typedef $$SyncLogTableUpdateCompanionBuilder = SyncLogCompanion Function({
  Value<int> id,
  Value<DateTime> startedAt,
  Value<DateTime> finishedAt,
  Value<String> status,
  Value<int> transactions,
  Value<int> accounts,
  Value<String> errors,
  Value<String> items,
});

class $$SyncLogTableFilterComposer extends Composer<_$AppDatabase, $SyncLogTable> {
  $$SyncLogTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get finishedAt =>
      $composableBuilder(column: $table.finishedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get transactions =>
      $composableBuilder(column: $table.transactions, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get accounts =>
      $composableBuilder(column: $table.accounts, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get errors =>
      $composableBuilder(column: $table.errors, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get items =>
      $composableBuilder(column: $table.items, builder: (column) => ColumnFilters(column));
}

class $$SyncLogTableOrderingComposer extends Composer<_$AppDatabase, $SyncLogTable> {
  $$SyncLogTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get finishedAt =>
      $composableBuilder(column: $table.finishedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get transactions =>
      $composableBuilder(column: $table.transactions, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get accounts =>
      $composableBuilder(column: $table.accounts, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get errors =>
      $composableBuilder(column: $table.errors, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get items =>
      $composableBuilder(column: $table.items, builder: (column) => ColumnOrderings(column));
}

class $$SyncLogTableAnnotationComposer extends Composer<_$AppDatabase, $SyncLogTable> {
  $$SyncLogTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt => $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get finishedAt =>
      $composableBuilder(column: $table.finishedAt, builder: (column) => column);

  GeneratedColumn<String> get status => $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get transactions => $composableBuilder(column: $table.transactions, builder: (column) => column);

  GeneratedColumn<int> get accounts => $composableBuilder(column: $table.accounts, builder: (column) => column);

  GeneratedColumn<String> get errors => $composableBuilder(column: $table.errors, builder: (column) => column);

  GeneratedColumn<String> get items => $composableBuilder(column: $table.items, builder: (column) => column);
}

class $$SyncLogTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncLogTable,
          SyncLogRow,
          $$SyncLogTableFilterComposer,
          $$SyncLogTableOrderingComposer,
          $$SyncLogTableAnnotationComposer,
          $$SyncLogTableCreateCompanionBuilder,
          $$SyncLogTableUpdateCompanionBuilder,
          (SyncLogRow, BaseReferences<_$AppDatabase, $SyncLogTable, SyncLogRow>),
          SyncLogRow,
          PrefetchHooks Function()
        > {
  $$SyncLogTableTableManager(_$AppDatabase db, $SyncLogTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SyncLogTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SyncLogTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SyncLogTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime> finishedAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> transactions = const Value.absent(),
                Value<int> accounts = const Value.absent(),
                Value<String> errors = const Value.absent(),
                Value<String> items = const Value.absent(),
              }) => SyncLogCompanion(
                id: id,
                startedAt: startedAt,
                finishedAt: finishedAt,
                status: status,
                transactions: transactions,
                accounts: accounts,
                errors: errors,
                items: items,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime startedAt,
                required DateTime finishedAt,
                required String status,
                Value<int> transactions = const Value.absent(),
                Value<int> accounts = const Value.absent(),
                Value<String> errors = const Value.absent(),
                Value<String> items = const Value.absent(),
              }) => SyncLogCompanion.insert(
                id: id,
                startedAt: startedAt,
                finishedAt: finishedAt,
                status: status,
                transactions: transactions,
                accounts: accounts,
                errors: errors,
                items: items,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncLogTable, SyncLogRow>(table),
                  BaseReferences<_$AppDatabase, $SyncLogTable, SyncLogRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncLogTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncLogTable,
      SyncLogRow,
      $$SyncLogTableFilterComposer,
      $$SyncLogTableOrderingComposer,
      $$SyncLogTableAnnotationComposer,
      $$SyncLogTableCreateCompanionBuilder,
      $$SyncLogTableUpdateCompanionBuilder,
      (SyncLogRow, BaseReferences<_$AppDatabase, $SyncLogTable, SyncLogRow>),
      SyncLogRow,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableCreateCompanionBuilder = SettingsCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SettingsTableUpdateCompanionBuilder = SettingsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SettingsTableFilterComposer extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$SettingsTableOrderingComposer extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$SettingsTableAnnotationComposer extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key => $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value => $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTable,
          SettingRow,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (SettingRow, BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$AppDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTable, SettingRow>(table),
                  BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTable,
      SettingRow,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (SettingRow, BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>),
      SettingRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$TransactionsTableTableManager get transactions => $$TransactionsTableTableManager(_db, _db.transactions);
  $$AccountsTableTableManager get accounts => $$AccountsTableTableManager(_db, _db.accounts);
  $$BillsTableTableManager get bills => $$BillsTableTableManager(_db, _db.bills);
  $$UserMarksTableTableManager get userMarks => $$UserMarksTableTableManager(_db, _db.userMarks);
  $$RecurringsTableTableManager get recurrings => $$RecurringsTableTableManager(_db, _db.recurrings);
  $$BudgetLimitsTableTableManager get budgetLimits => $$BudgetLimitsTableTableManager(_db, _db.budgetLimits);
  $$SyncLogTableTableManager get syncLog => $$SyncLogTableTableManager(_db, _db.syncLog);
  $$SettingsTableTableManager get settings => $$SettingsTableTableManager(_db, _db.settings);
}
