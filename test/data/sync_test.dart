// Sync com a Pluggy simulada e o banco em memória (dados sintéticos).
import 'dart:convert';

import 'package:controle_financeiro/data/credentials.dart';
import 'package:controle_financeiro/data/db.dart';
import 'package:controle_financeiro/data/pluggy_client.dart';
import 'package:controle_financeiro/data/sync.dart';
import 'package:controle_financeiro/domain/domain.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const itemA = 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee';
const itemB = 'bbbbbbbb-bbbb-4ccc-8ddd-eeeeeeeeeeee';

http.Response json(Object body, [int status = 200]) => http.Response.bytes(utf8.encode(jsonEncode(body)), status);

Map<String, Object?> tx(String id, String date, num amount, {String status = 'POSTED', String bill = ''}) => {
  'id': id,
  'date': '${date}T12:00:00.000Z',
  'description': 'Loja $id',
  'amount': amount,
  'status': status,
  if (bill.isNotEmpty) 'creditCardMetadata': {'paymentType': 'SINGLE', 'billForecastDate': bill},
};

/// Pluggy falsa e mutável: cada teste ajusta o que os bancos devolvem.
class FakePluggy {
  String secret = 'segredo';
  final Map<String, String> itemStatus = {itemA: 'UPDATED', itemB: 'UPDATED'};
  final Map<String, List<Map<String, Object?>>> accounts = {
    itemA: [
      {'id': 'contaA', 'name': 'Banco A - IP', 'type': 'BANK'},
      {'id': 'cartaoA', 'name': 'Cartão A', 'type': 'CREDIT', 'balance': 0},
    ],
    itemB: [
      {'id': 'contaB', 'name': 'Banco B - IP', 'type': 'BANK'},
    ],
  };
  final Map<String, List<Map<String, Object?>>> txs = {'contaA': [], 'cartaoA': [], 'contaB': []};
  final Map<String, List<Map<String, Object?>>> bills = {'cartaoA': []};

  /// Ids de item ou de conta que respondem com erro 500.
  final Set<String> failing = {};

  /// Ids de conta que respondem 200 sem a lista `results`.
  final Set<String> noResults = {};
  int authCount = 0;

  MockClient get client => MockClient((req) async {
    final q = req.url.queryParameters;
    final path = req.url.path;
    if (path == '/auth') {
      authCount++;
      final ok = (jsonDecode(req.body) as Map<String, Object?>)['clientSecret'] == secret;
      return ok ? json({'apiKey': 'k'}) : json({'message': 'invalid'}, 401);
    }
    final target = path.startsWith('/items/') ? path.substring(7) : (q['itemId'] ?? q['accountId'] ?? '');
    if (failing.contains(target)) return json({'message': 'fora do ar'}, 500);
    if (noResults.contains(target)) return json({'message': 'ok'});
    if (path.startsWith('/items/')) {
      return json({'id': target, 'status': itemStatus[target], 'lastUpdatedAt': '2026-12-03T10:00:00.000Z'});
    }
    return switch (path) {
      '/accounts' => json({'results': accounts[target] ?? []}),
      '/v2/transactions' => json({'results': txs[target] ?? []}),
      '/bills' => json({'results': bills[target] ?? []}),
      _ => json({'message': 'not found'}, 404),
    };
  });
}

void main() {
  late AppDatabase db;
  late FakePluggy fake;
  late SyncService sync;
  const creds = Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA, itemB]);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    fake = FakePluggy();
    sync = SyncService(
      db,
      (c) => PluggyClient(
        clientId: c.clientId,
        clientSecret: c.clientSecret,
        httpClient: fake.client,
        sleep: (_) async {},
      ),
      now: () => DateTime.utc(2026, 12, 4, 15),
    );
  });
  tearDown(() => db.close());

  Future<Map<String, String>> statusById() async => {for (final t in await db.allTransactions()) t.id: t.status};

  test('primeiro sync grava contas, transações, faturas e o log', () async {
    fake.txs['contaA'] = [tx('a1', '2026-12-01', -30)];
    fake.txs['cartaoA'] = [tx('c1', '2026-11-20', 50, bill: '2026-12')];
    fake.txs['contaB'] = [tx('b1', '2026-12-02', -10)];
    fake.bills['cartaoA'] = [
      {
        'id': 'f1',
        'dueDate': '2026-12-08T00:00:00.000Z',
        'billClosingDate': '2026-12-01T00:00:00.000Z',
        'totalAmount': 50,
      },
    ];

    final r = await sync.run(creds);
    expect(r.status, SyncStatus.ok);
    expect(r.errors, isEmpty);
    expect([r.transactions, r.accounts], [3, 3]);
    expect(r.summary, 'Sincronizado: 3 transações de 3 contas.');

    final c = await db.counts();
    expect([c.transactions, c.accounts, c.bills], [3, 3, 1]);
    expect((await db.allTransactions()).map((t) => t.id), ['b1', 'a1', 'c1']); // mais recente primeiro
    expect((await db.allBills()).single.totalAmount, 50);
    final card = (await db.allTransactions()).firstWhere((t) => t.id == 'c1');
    expect([card.accountType, card.billMonth, card.amount], ['CREDIT', '2026-12', 50]);

    final log = (await db.lastSyncLog())!;
    expect([log.status, log.transactions, log.accounts], ['ok', 3, 3]);
    final items = jsonDecode(log.items) as Map<String, Object?>;
    expect((items[itemA]! as Map<String, Object?>)['label'], 'Banco A');
  });

  test('o que veio agora substitui; o histórico que a Pluggy não devolve mais fica', () async {
    fake.txs['contaA'] = [tx('velha', '2025-01-10', -5), tx('p1', '2026-12-03', -20, status: 'PENDING')];
    await sync.run(creds);

    fake.txs['contaA'] = [tx('p1', '2026-12-03', -22)]; // postou com valor novo; "velha" saiu da janela
    await sync.run(creds);

    final byId = {for (final t in await db.allTransactions()) t.id: t};
    expect(byId.keys, containsAll(['velha', 'p1']));
    expect([byId['p1']!.status, byId['p1']!.amount], ['POSTED', -22]);
  });

  test('pendentes que sumiram saem só das contas que sincronizaram', () async {
    fake.txs['contaA'] = [tx('pA', '2026-12-03', -20, status: 'PENDING')];
    fake.txs['contaB'] = [tx('pB', '2026-12-03', -15, status: 'PENDING'), tx('ok', '2026-12-01', -1)];
    await sync.run(creds);

    // as duas pendentes sumiram, mas o banco B está fora do ar
    fake.txs['contaA'] = [];
    fake.txs['contaB'] = [];
    fake.failing.add(itemB);
    final r = await sync.run(creds);

    expect(r.status, SyncStatus.partial);
    expect(r.errors.single, startsWith('Banco bbbbbbbb…: '));
    expect(await statusById(), {'pB': 'PENDING', 'ok': 'POSTED'});
  });

  test('uma conta com erro não derruba as outras do mesmo banco', () async {
    fake.txs['contaA'] = [tx('pA', '2026-12-03', -20, status: 'PENDING')];
    fake.txs['cartaoA'] = [tx('pC', '2026-12-03', 9, status: 'PENDING', bill: '2027-01')];
    await sync.run(creds);

    fake.txs['contaA'] = [];
    fake.txs['cartaoA'] = [];
    fake.failing.add('cartaoA');
    final r = await sync.run(creds);

    expect(r.status, SyncStatus.partial);
    expect(r.errors.single, startsWith('Banco A, conta Cartão · Cartão A: '));
    expect((await statusById()).keys, ['pC']); // pA saiu (conta sincronizou); pC ficou
  });

  test('marcações do usuário sobrevivem ao sync', () async {
    fake.txs['contaA'] = [tx('a1', '2026-12-01', -30)];
    await sync.run(creds);
    await db.setIgnored('a1', true);
    await db.setIgnored('compra-parcelada', true);
    await db
        .into(db.recurrings)
        .insert(
          RecurringsCompanion.insert(
            name: 'Streaming',
            amount: 30,
            accountId: 'contaA',
            matchText: 'streaming',
            createdAt: DateTime(2026),
          ),
        );
    await db
        .into(db.budgetLimits)
        .insert(
          BudgetLimitsCompanion.insert(
            category: 'Mercado',
            amount: 800,
            effectiveMonth: '2026-12',
            createdAt: DateTime(2026),
          ),
        );

    fake.txs['contaA'] = [tx('a1', '2026-12-01', -31)];
    await sync.run(creds);

    expect(await db.ignoredKeys(), {'a1', 'compra-parcelada'});
    expect(await db.select(db.recurrings).get(), hasLength(1));
    expect(await db.select(db.budgetLimits).get(), hasLength(1));
    await db.setIgnored('a1', false);
    expect(await db.ignoredKeys(), {'compra-parcelada'});
  });

  test('"Não contar" numa parcela sobrevive ao sync e vale para as parcelas que chegarem', () async {
    Map<String, Object?> parcela(String id, int n, String bill, {String status = 'POSTED'}) => {
      ...tx(id, '2026-1${n - 1}-10', 100, status: status, bill: bill),
      'description': 'Notebook $n/10',
      'creditCardMetadata': {
        'paymentType': 'INSTALLMENT',
        'billForecastDate': bill,
        'installmentNumber': n,
        'totalInstallments': 10,
        'purchaseDate': '2026-09-10T12:00:00.000Z',
      },
    };
    fake.txs['cartaoA'] = [parcela('n1', 1, '2026-11'), tx('av', '2026-11-12', 40, bill: '2026-12')];
    await sync.run(creds);
    final first = classifyAll(await db.allTransactions());
    await db.setIgnored(first.firstWhere((t) => t.id == 'n1').key, true);
    await db.setIgnored(first.firstWhere((t) => t.id == 'av').key, true);

    // chega a parcela 2 (id novo), e a à vista continua
    fake.txs['cartaoA'] = [
      parcela('n1', 1, '2026-11'),
      parcela('n2', 2, '2026-12', status: 'PENDING'),
      tx('av', '2026-11-12', 40, bill: '2026-12'),
      tx('outra', '2026-11-13', 25, bill: '2026-12'),
    ];
    await sync.run(creds);
    final after = {
      for (final t in classifyAll(await db.allTransactions(), ignoredKeys: await db.ignoredKeys())) t.id: t,
    };
    expect([after['n1']!.isIgnored, after['n2']!.isIgnored, after['av']!.isIgnored], [true, true, true]);
    expect(after['outra']!.isIgnored, isFalse); // à vista: só o item marcado
  });

  test('banco tirado da configuração deixa de contar; as marcações dos outros ficam', () async {
    fake.txs['contaA'] = [tx('a1', '2026-12-01', -30)];
    fake.txs['cartaoA'] = [tx('c1', '2026-11-20', 50, bill: '2026-12')];
    fake.txs['contaB'] = [tx('b1', '2026-12-02', -10)];
    await sync.run(creds);
    await db.setIgnored('id:a1', true);
    await db.setIgnored('id:b1', true);

    // só o banco A continua, mas ele está fora do ar: nada é apagado ainda
    fake.failing.add(itemA);
    final failed = await sync.run(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    expect(failed.status, SyncStatus.error);
    expect((await db.allAccounts()).map((a) => a.id), contains('contaB'));

    fake.failing.clear();
    final r = await sync.run(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    expect(r.status, SyncStatus.ok);
    expect((await db.allTransactions()).map((t) => t.accountId).toSet(), {'contaA', 'cartaoA'});
    expect((await db.allAccounts()).map((a) => a.id).toSet(), {'contaA', 'cartaoA'});
    expect(await db.ignoredKeys(), containsAll(['id:a1']));
  });

  test('faturas mescladas por id: as antigas ficam, a atual é atualizada', () async {
    Map<String, Object?> bill(String id, String due, num total) => {
      'id': id,
      'dueDate': '${due}T00:00:00.000Z',
      'billClosingDate': '${due}T00:00:00.000Z',
      'totalAmount': total,
    };
    fake.bills['cartaoA'] = [bill('f1', '2026-11-08', 100), bill('f2', '2026-12-08', 40)];
    await sync.run(creds);
    fake.bills['cartaoA'] = [bill('f2', '2026-12-08', 60)];
    await sync.run(creds);

    expect([for (final b in await db.allBills()) '${b.id}:${b.totalAmount}'], ['f2:60.0', 'f1:100.0']);
  });

  test('fatura sem data de fechamento fica de fora, com aviso', () async {
    fake.bills['cartaoA'] = [
      {'id': 'f1', 'dueDate': '2026-12-08T00:00:00.000Z', 'billClosingDate': '2026-12-01T00:00:00.000Z'},
      {'id': 'f2', 'dueDate': '2027-01-08T00:00:00.000Z', 'billClosingDate': null},
    ];
    final r = await sync.run(creds);

    expect(r.status, SyncStatus.partial);
    expect(r.errors.single, 'Faturas do cartão Cartão A: 1 sem data de vencimento ou de fechamento (ficaram de fora).');
    expect((await db.allBills()).map((b) => b.id), ['f1']);
  });

  test('avisos dos bancos entram no resultado e no log', () async {
    fake.itemStatus[itemB] = 'OUTDATED';
    fake.accounts[itemA]![1]['balance'] = 50; // limite usado e nenhuma compra
    final r = await sync.run(creds);

    expect(r.status, SyncStatus.partial);
    expect(r.errors, [
      startsWith('Banco A, Cartão · Cartão A: o banco informa'),
      'Banco B: a última atualização no Meu Pluggy falhou; os dados podem estar desatualizados.',
    ]);
    final log = SyncResult.fromLog((await db.lastSyncLog())!);
    expect(log.errors, hasLength(2));
    expect(log.status, SyncStatus.partial);
  });

  test('credencial recusada: falha sem mexer nos dados e fica no log', () async {
    fake.txs['contaA'] = [tx('a1', '2026-12-01', -30)];
    await sync.run(creds);
    fake.secret = 'outro';

    final r = await sync.run(creds);
    expect(r.status, SyncStatus.error);
    expect(r.errors.single, contains('Confira as credenciais'));
    expect((await statusById()).keys, ['a1']);
    expect((await db.syncLogs()).map((l) => l.status), ['error', 'ok']);
  });

  test('todos os bancos falhando: erro, e nada é apagado', () async {
    fake.txs['contaA'] = [tx('pA', '2026-12-03', -20, status: 'PENDING')];
    await sync.run(creds);
    fake.failing.addAll([itemA, itemB]);

    final r = await sync.run(creds);
    expect(r.status, SyncStatus.error);
    expect(r.summary, 'Falhou: 0 transações de 0 contas.');
    expect((await statusById()).keys, ['pA']);
    expect((await db.counts()).accounts, 3);
  });

  test('id repetido na resposta da Pluggy não derruba o sync: fica uma linha e vai para o log', () async {
    fake.txs['contaA'] = [tx('a1', '2026-12-01', -30), tx('a1', '2026-12-01', -31)];
    final r = await sync.run(creds);

    expect(r.status, SyncStatus.ok);
    expect([for (final t in await db.allTransactions()) '${t.id}:${t.amount}'], ['a1:-31.0']); // a última vence
    expect((await db.lastSyncLog())!.status, 'ok');
  });

  test('erro ao gravar no aparelho vira execução com erro no log, sem lançar', () async {
    final failing = _FailingWriteDb();
    addTearDown(failing.close);
    final s = SyncService(
      failing,
      (c) => PluggyClient(
        clientId: c.clientId,
        clientSecret: c.clientSecret,
        httpClient: fake.client,
        sleep: (_) async {},
      ),
      now: () => DateTime.utc(2026, 12, 4, 15),
    );
    final r = await s.run(creds);

    expect(r.status, SyncStatus.error);
    expect(r.errors.single, contains('Não foi possível gravar os dados no aparelho'));
    expect((await failing.lastSyncLog())!.status, 'error');
  });

  test('paginação que não termina: grava o que veio, com aviso, sem apagar pendentes', () async {
    fake.txs['contaA'] = [tx('pA', '2026-12-03', -20, status: 'PENDING'), tx('velha', '2026-11-03', -5)];
    await sync.run(creds);

    final truncating = SyncService(
      db,
      (c) => _TruncatingClient(fake, {
        'contaA': [tx('novaA', '2026-12-04', -7)],
      }),
      now: () => DateTime.utc(2026, 12, 4, 15),
    );
    final r = await truncating.run(creds);
    expect(r.status, SyncStatus.partial);
    expect(r.errors.single, contains('paginação de transações não terminou'));
    expect((await statusById()).keys, containsAll(['pA', 'velha', 'novaA']));
  });

  test('resposta 200 sem resultados é erro da conta: as pendentes dela ficam', () async {
    fake.txs['contaA'] = [tx('pA', '2026-12-03', -20, status: 'PENDING')];
    await sync.run(creds);

    fake.noResults.add('contaA');
    final r = await sync.run(creds);
    expect(r.status, SyncStatus.partial);
    expect(r.errors.single, contains('resposta sem a lista de resultados'));
    expect((await statusById())['pA'], 'PENDING');
  });

  test('chamadas simultâneas usam a mesma execução', () async {
    final results = await Future.wait([sync.run(creds), sync.run(creds)]);
    expect(identical(results[0], results[1]), isTrue);
    expect(fake.authCount, 1);
    await sync.run(creds);
    expect(fake.authCount, 2);
  });

  test('o log guarda só as $syncLogKeep últimas execuções', () async {
    for (var i = 0; i < syncLogKeep + 5; i++) {
      await db.addSyncLog(
        SyncLogCompanion.insert(
          startedAt: DateTime(2026),
          finishedAt: DateTime(2026),
          status: 'ok',
          transactions: Value(i),
        ),
      );
    }
    final logs = await db.syncLogs();
    expect(logs, hasLength(syncLogKeep));
    expect([logs.first.transactions, logs.last.transactions], [syncLogKeep + 4, 5]);
  });
}

/// Banco que falha ao gravar o resultado do sync (ex.: disco cheio).
class _FailingWriteDb extends AppDatabase {
  _FailingWriteDb() : super(NativeDatabase.memory());

  @override
  Future<void> replaceSyncedData({
    required List<Account> accounts,
    required List<Tx> transactions,
    required List<Bill> bills,
    Set<String> removedAccountIds = const {},
  }) async => throw StateError('disco cheio');
}

/// Cliente cujo cursor de transações não termina nas contas dadas: devolve só as dadas.
class _TruncatingClient extends PluggyClient {
  _TruncatingClient(FakePluggy fake, this.partial)
    : super(clientId: 'id', clientSecret: 'segredo', httpClient: fake.client, sleep: (_) async {});

  final Map<String, List<Map<String, Object?>>> partial;

  @override
  Future<List<Tx>> transactions(Account account) async {
    final p = partial[account.id];
    if (p == null) return super.transactions(account);
    throw PluggyTruncatedException('a paginação de transações não terminou', [
      for (final t in p) normalizePluggyTx(t, account),
    ]);
  }
}
