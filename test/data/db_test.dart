// Banco local: preferências e migração de schema.
import 'dart:io';

import 'package:controle_financeiro/data/db.dart';
import 'package:controle_financeiro/domain/domain.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('salário: vazio, salvo, trocado e apagado', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    expect(await db.salary(), isNull);
    await db.setSalary(5000.5);
    expect(await db.salary(), 5000.5);
    await db.setSalary(6000);
    expect(await db.salary(), 6000);
    await db.setSalary(null);
    expect(await db.salary(), isNull);
  });

  test('migração v1 → v2 cria a tabela de preferências e mantém os dados', () async {
    final dir = await Directory.systemTemp.createTemp('db_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // monta um banco v1: o schema atual sem app_settings e com user_version = 1
    final v1 = AppDatabase(NativeDatabase(file));
    await v1.setIgnored('compra', true);
    await v1.customStatement('DROP TABLE app_settings');
    await v1.customStatement('PRAGMA user_version = 1');
    await v1.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect(await db.ignoredKeys(), {'compra'});
    await db.setSalary(3000);
    expect(await db.salary(), 3000);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), db.schemaVersion);
  });

  test('migração v2 → v3 converte as marcações das compras parceladas para a chave nova', () async {
    final dir = await Directory.systemTemp.createTemp('db_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    Tx parcel(String id, int n, String bill, String pd, double amount, {String desc = 'Loja Parcelada'}) => Tx(
      id: id,
      accountId: 'card',
      accountType: accountTypeCredit,
      dateIso: '${monthAdd(bill, -1)}-10T12:00:00Z',
      amount: amount,
      description: '$desc $n/10',
      paymentType: 'INSTALLMENT',
      billMonth: bill,
      installmentNumber: n,
      totalInstallments: 10,
      purchaseDate: pd,
    );
    final txs = [
      // compra marcada pela 2/10; o banco mudou a data da compra na 3/10
      parcel('p2', 2, '2026-12', '2026-10-13T00:00:00Z', 100),
      parcel('p3', 3, '2027-01', '2026-11-13T00:00:00Z', 100),
      // compra sem data da compra, marcada pela chave com o valor arredondado
      parcel('s1', 1, '2026-12', '', 33.50, desc: 'Outra Loja'),
      parcel('s2', 2, '2027-01', '', 33.49, desc: 'Outra Loja'),
      // compra que nunca foi marcada
      parcel('n1', 1, '2026-12', '2026-11-01T00:00:00Z', 50, desc: 'Sem Marca'),
      const Tx(id: 'pix', accountId: 'bank', accountType: accountTypeBank, dateIso: '2026-11-10T12:00:00Z', amount: -9),
    ];

    // banco v2: chaves antigas (data da compra ou valor arredondado) e user_version = 2
    final v2 = AppDatabase(NativeDatabase(file));
    await v2.replaceSyncedData(accounts: const [], transactions: txs, bills: const []);
    await v2.setIgnored('card|2026-10-13|10|loja parcelada', true, at: DateTime.utc(2026, 11, 1));
    await v2.setIgnored('card|outra loja|10|34', true, at: DateTime.utc(2026, 11, 2));
    await v2.setIgnored('id:pix', true, at: DateTime.utc(2026, 11, 3));
    await v2.setIgnored('chave-sem-transacao', true, at: DateTime.utc(2026, 11, 4));
    await v2.customStatement('PRAGMA user_version = 2');
    await v2.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final keys = await db.ignoredKeys();
    expect(keys, {
      purchaseKey(txs[0]),
      purchaseKey(txs[2]),
      'id:pix',
      'chave-sem-transacao', // sem transação para converter: fica como está
    });
    final ignored = {
      for (final t in classifyAll(await db.allTransactions(), ignoredKeys: keys))
        if (t.isIgnored) t.id,
    };
    // a 3/10 (data da compra mudada) e a 2/10 da compra sem data, que antes ficavam de fora, agora contam como marcadas
    expect(ignored, {'p2', 'p3', 's1', 's2', 'pix'});
  });

  test('migração v3 → v4 apaga a tabela de orçamentos e mantém os dados', () async {
    final dir = await Directory.systemTemp.createTemp('db_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // monta um banco v3: o schema atual mais budget_limits e com user_version = 3
    final v3 = AppDatabase(NativeDatabase(file));
    await v3.setIgnored('id:compra', true);
    await v3.setSalary(3000);
    await v3.customStatement(
      'CREATE TABLE budget_limits (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, category TEXT NOT NULL, '
      'amount REAL NOT NULL, effective_month TEXT NOT NULL, created_at INTEGER NOT NULL)',
    );
    await v3.customStatement('PRAGMA user_version = 3');
    await v3.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect(await db.ignoredKeys(), {'id:compra'});
    expect(await db.salary(), 3000);
    final tables = await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'table'").get();
    expect([for (final t in tables) t.read<String>('name')], isNot(contains('budget_limits')));
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 4);
  });
}
