/// Banco local (drift/SQLite). Guarda só no aparelho o que veio da Pluggy e o que o
/// usuário marcou.
///
/// As marcações do usuário e as recorrentes ficam em tabelas à parte,
/// chaveadas por `itemKey`/id, e não nas linhas de transação: o sync troca as
/// transações e nunca encosta nelas.
library;

import 'dart:convert';

import 'package:drift/drift.dart';

import '../domain/domain.dart';

part 'db.g.dart';

@DataClassName('TxRow')
class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text()();
  TextColumn get accountType => text()();
  TextColumn get dateIso => text()();
  RealColumn get amount => real()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get status => text().withDefault(const Constant('POSTED'))();
  TextColumn get pluggyCategory => text().withDefault(const Constant(''))();
  TextColumn get paymentType => text().withDefault(const Constant(''))();
  TextColumn get billMonth => text().withDefault(const Constant(''))();
  IntColumn get installmentNumber => integer().nullable()();
  IntColumn get totalInstallments => integer().nullable()();
  TextColumn get purchaseDate => text().withDefault(const Constant(''))();
  TextColumn get counterparty => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('AccountRow')
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get itemId => text()();
  TextColumn get name => text().withDefault(const Constant(''))();
  TextColumn get type => text()();
  TextColumn get subtype => text().withDefault(const Constant(''))();
  RealColumn get balance => real().withDefault(const Constant(0))();
  RealColumn get creditLimit => real().nullable()();
  RealColumn get availableCredit => real().nullable()();
  TextColumn get balanceDueDate => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('BillRow')
class Bills extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text()();
  TextColumn get dueDate => text()();
  TextColumn get closingDate => text()();
  RealColumn get totalAmount => real().withDefault(const Constant(0))();
  RealColumn get minimumPayment => real().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Marcações do usuário. `key` é o `itemKey`: a compra parcelada inteira (`purchaseKey`)
/// ou `id:` + o id da transação (à vista, Pix, débito).
@DataClassName('UserMarkRow')
class UserMarks extends Table {
  TextColumn get key => text()();

  /// "Não contar" (#15).
  BoolColumn get ignored => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Cobranças recorrentes (#16), no cartão ou na conta corrente.
@DataClassName('RecurringRow')
class Recurrings extends Table {
  @override
  String get tableName => 'recurring';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  RealColumn get amount => real()();
  TextColumn get accountId => text()();

  /// Texto que reconhece a cobrança real na descrição (sem maiúsculas nem acentos).
  TextColumn get matchText => text()();

  /// Transação que originou a recorrente (null: criada à mão ou por sugestão).
  TextColumn get sourceTxId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

@DataClassName('SyncLogRow')
class SyncLog extends Table {
  @override
  String get tableName => 'sync_log';

  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get finishedAt => dateTime()();

  /// ok, partial ou error.
  TextColumn get status => text()();
  IntColumn get transactions => integer().withDefault(const Constant(0))();
  IntColumn get accounts => integer().withDefault(const Constant(0))();

  /// Um aviso/erro por linha.
  TextColumn get errors => text().withDefault(const Constant(''))();

  /// JSON por itemId: status, lastUpdatedAt, connector, label, accounts.
  TextColumn get items => text().withDefault(const Constant('{}'))();
}

/// Preferências do usuário guardadas no aparelho (chave → valor em texto).
@DataClassName('SettingRow')
class Settings extends Table {
  @override
  String get tableName => 'app_settings';

  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

const String _kSalary = 'salary';
const String _kLock = 'lock_enabled';

/// Quantas execuções o log guarda.
const int syncLogKeep = 100;

@DriftDatabase(tables: [Transactions, Accounts, Bills, UserMarks, Recurrings, SyncLog, Settings])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// v2: tabela de preferências (salário).
  /// v3: chave nova do "Não contar" nas compras parceladas (`purchaseKey`); o schema
  /// não muda, só as marcações antigas são convertidas (`_migrateMarkKeysV3`).
  /// v4: sai a tabela de orçamentos (`budget_limits`), que nunca foi usada.
  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(settings);
      if (from < 3) await _migrateMarkKeysV3();
      // pelo nome: a classe da tabela não existe mais
      if (from < 4) await m.deleteTable('budget_limits');
    },
  );

  /// Converte as marcações de compras parceladas da chave da v2 (com a data da compra ou
  /// o valor arredondado) para a chave atual, a partir das transações guardadas. Cada
  /// chave antiga vira a chave nova de cada parcela que ela marcava; se duas antigas
  /// caem na mesma nova, vale a alteração mais recente. Chaves sem nenhuma transação
  /// guardada ficam como estão (não casam com nada, mas não se perde o registro).
  Future<void> _migrateMarkKeysV3() async {
    final marks = [
      for (final m in await select(userMarks).get())
        if (!m.key.startsWith('id:')) m,
    ]..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
    if (marks.isEmpty) return;
    final byOldKey = <String, Set<String>>{};
    for (final t in await allTransactions()) {
      final old = _purchaseKeyV2(t);
      if (old.isNotEmpty) (byOldKey[old] ??= {}).add(purchaseKey(t));
    }
    for (final m in marks) {
      final keys = byOldKey[m.key];
      if (keys == null) continue;
      for (final k in keys) {
        await into(
          userMarks,
        ).insertOnConflictUpdate(UserMarksCompanion.insert(key: k, ignored: Value(m.ignored), updatedAt: m.updatedAt));
      }
      await (delete(userMarks)..where((u) => u.key.equals(m.key))).go();
    }
  }

  /// A chave da compra parcelada até a v2 (só para a migração).
  static String _purchaseKeyV2(Tx t) {
    if (!t.isInstallment) return '';
    final base = baseDescription(t.description).toLowerCase();
    final total = t.totalInstallments?.toString() ?? '';
    if (t.purchaseDate.isNotEmpty) {
      return [t.accountId, isoDay(t.purchaseDate), total, base].join('|');
    }
    return [t.accountId, base, total, t.amount.abs().round()].join('|');
  }

  // ------------------------------------------------------------ leitura

  Future<List<Tx>> allTransactions() async => [for (final r in await select(transactions).get()) _txOf(r)];

  Future<List<Account>> allAccounts() async => [for (final r in await select(accounts).get()) _accountOf(r)];

  Future<List<Bill>> allBills() async => [for (final r in await select(bills).get()) _billOf(r)];

  // ------------------------------------------------------------ sync

  /// Grava o resultado de um sync numa transação só: as contas são mescladas por id,
  /// e as transações e faturas (já mescladas por `mergeTransactions`/`mergeBills`)
  /// substituem as guardadas. `removedAccountIds` são contas de bancos que saíram da
  /// configuração: são apagadas. Marcações e recorrentes não mudam.
  Future<void> replaceSyncedData({
    required List<Account> accounts,
    required List<Tx> transactions,
    required List<Bill> bills,
    Set<String> removedAccountIds = const {},
  }) => transaction(() async {
    await batch((b) {
      if (removedAccountIds.isNotEmpty) b.deleteWhere(this.accounts, (a) => a.id.isIn(removedAccountIds));
      b.insertAllOnConflictUpdate(this.accounts, accounts.map(_accountRow));
      b.deleteAll(this.transactions);
      b.insertAll(this.transactions, transactions.map(_txRow));
      b.deleteAll(this.bills);
      b.insertAll(this.bills, bills.map(_billRow));
    });
  });

  /// Grava uma execução no log (`items`: o estado de cada banco, por itemId, para
  /// diagnóstico) e mantém só as [syncLogKeep] mais recentes.
  Future<void> addSyncLog(SyncResult result, {Map<String, Object?> items = const {}}) => transaction(() async {
    await into(syncLog).insert(
      SyncLogCompanion.insert(
        startedAt: result.startedAt,
        finishedAt: result.finishedAt,
        status: result.status.name,
        transactions: Value(result.transactions),
        accounts: Value(result.accounts),
        errors: Value(result.errors.map((e) => e.replaceAll('\n', ' ')).join('\n')),
        items: Value(jsonEncode(items)),
      ),
    );
    final keep =
        await (select(syncLog)
              ..orderBy([(l) => OrderingTerm.desc(l.id)])
              ..limit(syncLogKeep))
            .get();
    if (keep.length == syncLogKeep) {
      await (delete(syncLog)..where((l) => l.id.isSmallerThanValue(keep.last.id))).go();
    }
  });

  /// A última execução, como está gravada (com o JSON dos bancos).
  Future<SyncLogRow?> lastSyncLog() =>
      (select(syncLog)
            ..orderBy([(l) => OrderingTerm.desc(l.id)])
            ..limit(1))
          .getSingleOrNull();

  /// A última execução do sync (null: nunca sincronizou).
  Future<SyncResult?> lastSync() async {
    final row = await lastSyncLog();
    return row == null ? null : _syncResultOf(row);
  }

  /// As execuções guardadas, da mais recente para a mais antiga.
  Future<List<SyncResult>> syncHistory() async => [
    for (final r in await (select(syncLog)..orderBy([(l) => OrderingTerm.desc(l.id)])).get()) _syncResultOf(r),
  ];

  // ------------------------------------------------------------ marcações

  Future<void> setIgnored(String key, bool ignored, {DateTime? at}) => into(userMarks).insertOnConflictUpdate(
    UserMarksCompanion.insert(key: key, ignored: Value(ignored), updatedAt: at ?? DateTime.now()),
  );

  Future<Set<String>> ignoredKeys() async => {
    for (final m in await (select(userMarks)..where((m) => m.ignored.equals(true))).get()) m.key,
  };

  // ------------------------------------------------------------ recorrentes

  /// Por nome. O tipo de cada uma (cartão ou conta) vem de `accountsById`; vazio se a
  /// conta não existe mais.
  Future<List<Recurring>> allRecurrings(Map<String, Account> accountsById) async => [
    for (final r in await (select(recurrings)..orderBy([(r) => OrderingTerm.asc(r.name)])).get())
      _recurringOf(r, accountsById[r.accountId]?.type ?? ''),
  ];

  Future<int> addRecurring({
    required String name,
    required double amount,
    required String accountId,
    required String matchText,
    String? sourceTxId,
    DateTime? at,
  }) => into(recurrings).insert(
    RecurringsCompanion.insert(
      name: name,
      amount: amount,
      accountId: accountId,
      matchText: matchText,
      sourceTxId: Value(sourceTxId),
      createdAt: at ?? DateTime.now(),
    ),
  );

  Future<void> updateRecurring(
    int id, {
    required String name,
    required double amount,
    required String accountId,
    required String matchText,
  }) => (update(recurrings)..where((r) => r.id.equals(id))).write(
    RecurringsCompanion(
      name: Value(name),
      amount: Value(amount),
      accountId: Value(accountId),
      matchText: Value(matchText),
    ),
  );

  Future<void> deleteRecurring(int id) => (delete(recurrings)..where((r) => r.id.equals(id))).go();

  // ------------------------------------------------------------ preferências

  Future<String?> setting(String key) async =>
      (await (select(settings)..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  /// null apaga a preferência.
  Future<void> setSetting(String key, String? value) async {
    if (value == null) {
      await (delete(settings)..where((s) => s.key.equals(key))).go();
    } else {
      await into(settings).insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));
    }
  }

  /// Salário líquido mensal (null: ainda não informado). Vale para todos os meses.
  Future<double?> salary() async => double.tryParse(await setting(_kSalary) ?? '');

  /// null apaga o salário.
  Future<void> setSalary(double? value) => setSetting(_kSalary, value?.toString());

  /// Bloqueio com biometria/PIN ao abrir e ao voltar do segundo plano (desligado por padrão).
  Future<bool> lockEnabled() async => await setting(_kLock) == '1';

  Future<void> setLockEnabled(bool on) => setSetting(_kLock, on ? '1' : null);

  // ------------------------------------------------------------ conversões

  static Tx _txOf(TxRow r) => Tx(
    id: r.id,
    accountId: r.accountId,
    accountType: r.accountType,
    dateIso: r.dateIso,
    amount: r.amount,
    description: r.description,
    status: r.status,
    pluggyCategory: r.pluggyCategory,
    paymentType: r.paymentType,
    billMonth: r.billMonth,
    installmentNumber: r.installmentNumber,
    totalInstallments: r.totalInstallments,
    purchaseDate: r.purchaseDate,
    counterparty: r.counterparty,
  );

  static TransactionsCompanion _txRow(Tx t) => TransactionsCompanion.insert(
    id: t.id,
    accountId: t.accountId,
    accountType: t.accountType,
    dateIso: t.dateIso,
    amount: t.amount,
    description: Value(t.description),
    status: Value(t.status),
    pluggyCategory: Value(t.pluggyCategory),
    paymentType: Value(t.paymentType),
    billMonth: Value(t.billMonth),
    installmentNumber: Value(t.installmentNumber),
    totalInstallments: Value(t.totalInstallments),
    purchaseDate: Value(t.purchaseDate),
    counterparty: Value(t.counterparty),
  );

  static Account _accountOf(AccountRow r) => Account(
    id: r.id,
    itemId: r.itemId,
    name: r.name,
    type: r.type,
    subtype: r.subtype,
    balance: r.balance,
    creditLimit: r.creditLimit,
    availableCredit: r.availableCredit,
    balanceDueDate: r.balanceDueDate,
  );

  static AccountsCompanion _accountRow(Account a) => AccountsCompanion.insert(
    id: a.id,
    itemId: a.itemId,
    name: Value(a.name),
    type: a.type,
    subtype: Value(a.subtype),
    balance: Value(a.balance),
    creditLimit: Value(a.creditLimit),
    availableCredit: Value(a.availableCredit),
    balanceDueDate: Value(a.balanceDueDate),
  );

  static SyncResult _syncResultOf(SyncLogRow r) => SyncResult(
    status: SyncStatus.parse(r.status),
    startedAt: r.startedAt,
    finishedAt: r.finishedAt,
    errors: r.errors.isEmpty ? const [] : r.errors.split('\n'),
    transactions: r.transactions,
    accounts: r.accounts,
  );

  static Recurring _recurringOf(RecurringRow r, String accountType) => Recurring(
    id: r.id,
    name: r.name,
    amount: r.amount,
    accountId: r.accountId,
    accountType: accountType,
    matchText: r.matchText,
  );

  static Bill _billOf(BillRow r) => Bill(
    id: r.id,
    accountId: r.accountId,
    dueDate: r.dueDate,
    closingDate: r.closingDate,
    totalAmount: r.totalAmount,
    minimumPayment: r.minimumPayment,
  );

  static BillsCompanion _billRow(Bill b) => BillsCompanion.insert(
    id: b.id,
    accountId: b.accountId,
    dueDate: b.dueDate,
    closingDate: b.closingDate,
    totalAmount: Value(b.totalAmount),
    minimumPayment: Value(b.minimumPayment),
  );
}
