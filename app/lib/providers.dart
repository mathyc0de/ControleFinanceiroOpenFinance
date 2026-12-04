/// Injeção de dependências (Riverpod). Os testes sobrescrevem estes providers.
library;

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/credentials.dart';
import 'data/db.dart';
import 'data/pluggy_client.dart';
import 'data/sync.dart';
import 'domain/domain.dart';

final credentialsStoreProvider = Provider<CredentialsStore>((ref) => SecureCredentialsStore());

/// Cria um cliente da Pluggy para as credenciais dadas.
final pluggyClientFactoryProvider = Provider<PluggyClient Function(Credentials)>(
  (ref) =>
      (c) => PluggyClient(clientId: c.clientId, clientSecret: c.clientSecret),
);

/// Credenciais salvas no aparelho (null: ainda não configurado).
final credentialsProvider = AsyncNotifierProvider<CredentialsNotifier, Credentials?>(CredentialsNotifier.new);

class CredentialsNotifier extends AsyncNotifier<Credentials?> {
  @override
  Future<Credentials?> build() => ref.read(credentialsStoreProvider).load();

  Future<void> save(Credentials c) async {
    await ref.read(credentialsStoreProvider).save(c);
    state = AsyncData(c);
  }

  Future<void> clear() async {
    await ref.read(credentialsStoreProvider).clear();
    state = const AsyncData(null);
  }
}

/// Banco local. Os testes sobrescrevem com um banco em memória.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(driftDatabase(name: 'controle_financeiro'));
  ref.onDispose(db.close);
  return db;
});

final syncServiceProvider = Provider<SyncService>(
  (ref) => SyncService(ref.watch(databaseProvider), ref.watch(pluggyClientFactoryProvider)),
);

/// Última execução do log de sync (null: nunca sincronizou).
final lastSyncProvider = FutureProvider<SyncResult?>((ref) async {
  final row = await ref.watch(databaseProvider).lastSyncLog();
  return row == null ? null : SyncResult.fromLog(row);
});

/// As últimas execuções do sync, da mais recente para a mais antiga.
final syncLogsProvider = FutureProvider<List<SyncResult>>((ref) async {
  final rows = await ref.watch(databaseProvider).syncLogs();
  return [for (final r in rows) SyncResult.fromLog(r)];
});

/// Relógio do app (os testes fixam a data).
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Tudo o que o aparelho guarda, já classificado com as marcações do usuário.
class LocalData {
  const LocalData({required this.txs, required this.bills, required this.accounts});

  final List<ClassifiedTx> txs;
  final List<Bill> bills;
  final Map<String, Account> accounts;
}

final localDataProvider = FutureProvider<LocalData>((ref) async {
  final db = ref.watch(databaseProvider);
  final ignored = await db.ignoredKeys();
  return LocalData(
    txs: classifyAll(await db.allTransactions(), ignoredKeys: ignored),
    bills: await db.allBills(),
    accounts: {for (final a in await db.allAccounts()) a.id: a},
  );
});

/// Salário líquido mensal (null: ainda não informado).
final salaryProvider = AsyncNotifierProvider<SalaryNotifier, double?>(SalaryNotifier.new);

class SalaryNotifier extends AsyncNotifier<double?> {
  @override
  Future<double?> build() => ref.watch(databaseProvider).salary();

  Future<void> save(double? value) async {
    await ref.read(databaseProvider).setSalary(value);
    state = AsyncData(value);
  }
}

/// "Mês atual": quanto sai no mês e quanto resta do salário (null: sem transações).
final currentMonthProvider = FutureProvider<MonthForecast?>((ref) async {
  final data = await ref.watch(localDataProvider.future);
  final salary = await ref.watch(salaryProvider.future);
  if (data.txs.isEmpty) return null;
  final today = todayLocal(ref.read(clockProvider)());
  return forecastMonth(data.txs, data.bills, monthOf(today), today, salary ?? 0);
});

/// Dispara o sync e diz se há um em andamento.
final syncControllerProvider = NotifierProvider<SyncController, bool>(SyncController.new);

class SyncController extends Notifier<bool> {
  @override
  bool build() => false;

  /// Sincroniza com as credenciais salvas (sem credenciais: não faz nada).
  Future<SyncResult?> sync() async {
    final creds = await ref.read(credentialsProvider.future);
    if (creds == null) return null;
    state = true;
    try {
      return await ref.read(syncServiceProvider).run(creds);
    } finally {
      ref.invalidate(lastSyncProvider);
      ref.invalidate(syncLogsProvider);
      ref.invalidate(localDataProvider);
      if (ref.mounted) state = false;
    }
  }
}

/// Uma fatura da tela Faturas: o total de todos os cartões e o recorte por cartão.
class BillScreen {
  const BillScreen({required this.title, required this.all, required this.byCard});

  /// "Fatura atual" ou "Próxima fatura".
  final String title;
  final BillView all;
  final Map<String, BillView> byCard;
}

/// Fatura atual (vence no mês corrente) e a próxima, como na aba Faturas da planilha
/// (null: sem transações).
final billsProvider = FutureProvider<List<BillScreen>?>((ref) async {
  final data = await ref.watch(localDataProvider.future);
  if (data.txs.isEmpty) return null;
  final today = todayLocal(ref.read(clockProvider)());
  final cur = monthOf(today);
  return [
    for (final (title, month) in [('Fatura atual', cur), ('Próxima fatura', monthAdd(cur, 1))])
      BillScreen(
        title: title,
        all: billView(data.txs, data.bills, month, today),
        byCard: billViewsByCard(data.txs, data.bills, month, today),
      ),
  ];
});

/// Marcações do usuário nas listas.
final markActionsProvider = Provider<MarkActions>(MarkActions.new);

class MarkActions {
  MarkActions(this._ref);

  final Ref _ref;

  /// "Não contar" (#15). A chave é o `itemKey`: a compra parcelada inteira ou só o item.
  Future<void> setIgnored(ClassifiedTx t, bool ignored) async {
    await _ref.read(databaseProvider).setIgnored(t.key, ignored);
    _ref.invalidate(localDataProvider);
  }
}
