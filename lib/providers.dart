/// Injeção de dependências (Riverpod). Os testes sobrescrevem estes providers.
library;

import 'dart:async';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/credentials.dart';
import 'data/db.dart';
import 'data/device_auth.dart';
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
  (ref) =>
      SyncService(ref.watch(databaseProvider), ref.watch(pluggyClientFactoryProvider), now: ref.watch(clockProvider)),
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

/// Hoje em Brasília ('YYYY-MM-DD'). As telas do mês e das faturas dependem dele, e não
/// do relógio lido uma vez: ele vira sozinho à meia-noite e é relido quando o app volta
/// ao primeiro plano (`HomePage`), para o app aberto há dias não mostrar o mês velho.
final todayProvider = Provider<String>((ref) {
  final now = ref.watch(clockProvider)().toUtc();
  final today = todayLocal(now);
  final midnight = DateTime.parse('${today}T00:00:00Z').add(const Duration(days: 1)).add(brtOffset);
  final timer = Timer(midnight.difference(now) + const Duration(seconds: 1), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return today;
});

/// Tudo o que o aparelho guarda, já classificado com as marcações do usuário.
class LocalData {
  const LocalData({required this.txs, required this.bills, required this.accounts, this.recurrings = const []});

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
}

final localDataProvider = FutureProvider<LocalData>((ref) async {
  final db = ref.watch(databaseProvider);
  final ignored = await db.ignoredKeys();
  final accounts = {for (final a in await db.allAccounts()) a.id: a};
  return LocalData(
    txs: classifyAll(await db.allTransactions(), ignoredKeys: ignored),
    bills: await db.allBills(),
    accounts: accounts,
    recurrings: [
      for (final r in await db.allRecurrings())
        Recurring(
          id: r.id,
          name: r.name,
          amount: r.amount,
          accountId: r.accountId,
          accountType: accounts[r.accountId]?.type ?? '',
          matchText: r.matchText,
        ),
    ],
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
  final today = ref.watch(todayProvider);
  return forecastMonth(
    data.withProjected(today),
    data.bills,
    monthOf(today),
    today,
    salary ?? 0,
    includeCardEstimate: false, // só o lançado + recorrentes (decisão de 05/12/2026)
    recurrings: data.recurrings,
  );
});

/// Dispara o sync e diz se há um em andamento.
final syncControllerProvider = NotifierProvider<SyncController, bool>(SyncController.new);

class SyncController extends Notifier<bool> {
  @override
  bool build() => false;

  /// Sincroniza com as credenciais salvas (sem credenciais: não faz nada). Quem chama
  /// (abrir o app, puxar para atualizar) não trata erros: uma falha inesperada (ex.: ao
  /// gravar o log) devolve null, e a tela continua com o último sync do log.
  Future<SyncResult?> sync() async {
    final creds = await ref.read(credentialsProvider.future);
    if (creds == null) return null;
    state = true;
    try {
      return await ref.read(syncServiceProvider).run(creds);
    } catch (_) {
      return null;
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

/// Fatura atual (vence no mês corrente) e a próxima (null: sem transações). Sem a
/// estimativa de compras à vista (pouco confiável): só o que já foi lançado e as
/// recorrentes cadastradas.
final billsProvider = FutureProvider<List<BillScreen>?>((ref) async {
  final data = await ref.watch(localDataProvider.future);
  if (data.txs.isEmpty) return null;
  final today = ref.watch(todayProvider);
  final cur = monthOf(today);
  final txs = data.withProjected(today);
  return [
    for (final (title, month) in [('Fatura atual', cur), ('Próxima fatura', monthAdd(cur, 1))])
      BillScreen(
        title: title,
        all: billView(txs, data.bills, month, today, includeCardEstimate: false, recurrings: data.recurrings),
        byCard: billViewsByCard(txs, data.bills, month, today, includeCardEstimate: false, recurrings: data.recurrings),
      ),
  ];
});

/// Marcações do usuário nas listas.
final markActionsProvider = Provider<MarkActions>(MarkActions.new);

class MarkActions {
  MarkActions(this._ref);

  final Ref _ref;

  /// "Não contar" (#15). A chave é o `itemKey`: a compra parcelada inteira ou só o item.
  /// Desmarcar apaga todas as marcações que valem para o item: numa parcela, a marcação
  /// pode ter sido feita em outra parcela da mesma compra, com outro valor.
  Future<void> setIgnored(ClassifiedTx t, bool ignored) async {
    final db = _ref.read(databaseProvider);
    if (ignored) {
      await db.setIgnored(t.key, true);
    } else {
      for (final k in {t.key, ...IgnoredMarks(await db.ignoredKeys()).of(t.tx)}) {
        await db.setIgnored(k, false);
      }
    }
    _ref.invalidate(localDataProvider);
  }

  /// Cria (id null) ou altera uma recorrente.
  Future<void> saveRecurring({
    int? id,
    required String name,
    required double amount,
    required String accountId,
    required String matchText,
    String? sourceTxId,
  }) async {
    final db = _ref.read(databaseProvider);
    if (id == null) {
      await db.addRecurring(
        name: name,
        amount: amount,
        accountId: accountId,
        matchText: matchText,
        sourceTxId: sourceTxId,
      );
    } else {
      await db.updateRecurring(id, name: name, amount: amount, accountId: accountId, matchText: matchText);
    }
    _ref.invalidate(localDataProvider);
  }

  Future<void> deleteRecurring(int id) async {
    await _ref.read(databaseProvider).deleteRecurring(id);
    _ref.invalidate(localDataProvider);
  }
}

/// Tudo o que a aba Resumo mostra para um mês.
class SummaryView {
  const SummaryView({
    required this.month,
    required this.months,
    required this.categories,
    required this.spent,
    required this.previous,
    required this.income,
    required this.top,
    required this.series,
    required this.checks,
  });

  final String month;

  /// Meses disponíveis no seletor, do mais recente para o mais antigo.
  final List<String> months;
  final List<CategoryRow> categories;

  /// Gasto no mês e no mês anterior (soma das categorias) e entradas no mês.
  final double spent;
  final double previous;
  final double income;
  final List<CounterpartyRow> top;
  final List<MonthPoint> series;
  final List<BillCheckRow> checks;
}

/// Monta o Resumo de `month` (null: o mês mais recente com transações).
SummaryView? summaryOf(LocalData data, String? month, String today) {
  final months = availableMonths(data.txs, today);
  if (months.isEmpty) return null;
  final m = month != null && months.contains(month) ? month : months.first;
  final cats = byCategory(data.txs, m, today);
  return SummaryView(
    month: m,
    months: months,
    categories: cats,
    spent: round2(sumOf(cats, (r) => r.current)),
    previous: round2(sumOf(cats, (r) => r.previous)),
    income: round2(sumOf(data.txs.where((t) => t.kind == TxKind.income && t.month == m), (t) => t.amount)),
    top: topCounterparties(data.txs, m, today),
    series: monthlySeries(data.txs, today),
    checks: billCheck(data.txs, data.bills),
  );
}

/// Biometria/PIN do aparelho (os testes trocam por uma versão simulada).
final deviceAuthProvider = Provider<DeviceAuth>((ref) => LocalDeviceAuth());

/// Bloqueio ligado? Desligado por padrão.
final lockEnabledProvider = AsyncNotifierProvider<LockEnabledNotifier, bool>(LockEnabledNotifier.new);

class LockEnabledNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.watch(databaseProvider).lockEnabled();

  /// Liga (depois de confirmar com a biometria/PIN) ou desliga. Devolve a mensagem de
  /// erro para mostrar, ou null se deu certo (ou se a pessoa cancelou).
  Future<String?> set(bool on) async {
    if (on) {
      final auth = ref.read(deviceAuthProvider);
      if (!await auth.isSupported()) {
        return 'Este aparelho não tem biometria nem PIN, padrão ou senha configurados.';
      }
      try {
        if (!await auth.authenticate('Confirme para ligar o bloqueio do app')) return null;
      } on DeviceAuthException catch (e) {
        return e.message;
      }
    }
    await ref.read(databaseProvider).setLockEnabled(on);
    state = AsyncData(on);
    return null;
  }
}
