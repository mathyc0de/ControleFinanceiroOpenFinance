// Providers com o banco em memória (dados sintéticos).
import 'package:controle_financeiro/app/providers.dart';
import 'package:controle_financeiro/data/db.dart';
import 'package:controle_financeiro/domain/domain.dart';
import 'package:controle_financeiro/features/bills/bills_providers.dart';
import 'package:controle_financeiro/features/month/month_providers.dart';
import 'package:controle_financeiro/features/transactions/ledger_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer c;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 11, 20, 15)),
      ],
    );
  });
  tearDown(() async {
    c.dispose();
    await db.close();
  });

  test('desmarcar "Não contar" em outra parcela da compra desmarca a compra inteira', () async {
    Tx parcel(String id, int n, String bill, double amount) => Tx(
      id: id,
      accountId: 'card',
      accountType: accountTypeCredit,
      dateIso: '${monthAdd(bill, -1)}-10T12:00:00Z',
      amount: amount,
      description: 'Loja Parcelada $n/3',
      paymentType: 'INSTALLMENT',
      billMonth: bill,
      installmentNumber: n,
      totalInstallments: 3,
    );
    await db.replaceSyncedData(
      accounts: const [Account(id: 'card', itemId: 'i', type: accountTypeCredit)],
      transactions: [parcel('p1', 1, '2026-12', 100.01), parcel('p2', 2, '2027-01', 100)],
      bills: const [],
    );
    Future<Map<String, ClassifiedTx>> txs() async => {
      for (final t in (await c.read(localDataProvider.future)).txs) t.id: t,
    };
    final marks = c.read(marksActionsProvider);

    await marks.setIgnored((await txs())['p1']!, true);
    expect((await txs()).values.map((t) => t.isIgnored), [true, true]);
    await marks.setIgnored((await txs())['p2']!, false); // desmarca pela outra parcela
    expect((await txs()).values.map((t) => t.isIgnored), [false, false]);
    expect(await db.ignoredKeys(), isEmpty);
  });

  test('"Mês atual" e "Faturas" acompanham a virada do mês quando a data de hoje é relida', () async {
    final db2 = AppDatabase(NativeDatabase.memory());
    var now = DateTime.utc(2026, 11, 30, 20);
    final c2 = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db2), clockProvider.overrideWithValue(() => now)],
    );
    addTearDown(() async {
      c2.dispose();
      await db2.close();
    });
    await db2.replaceSyncedData(
      accounts: const [Account(id: 'bank', itemId: 'i', type: accountTypeBank)],
      transactions: const [
        Tx(id: 't', accountId: 'bank', accountType: accountTypeBank, dateIso: '2026-11-10T12:00:00Z', amount: -5),
      ],
      bills: const [],
    );
    final sub = c2.listen(currentMonthProvider, (_, _) {});
    final bills = c2.listen(billsProvider, (_, _) {});
    addTearDown(sub.close);
    addTearDown(bills.close);
    expect((await c2.read(currentMonthProvider.future))!.month, '2026-11');
    expect((await c2.read(billsProvider.future))!.first.all.billMonth, '2026-11');

    now = DateTime.utc(2026, 12, 1, 12); // o app ficou em segundo plano até o dia 1º
    c2.invalidate(todayProvider); // o que a HomePage faz ao voltar ao primeiro plano
    expect((await c2.read(currentMonthProvider.future))!.month, '2026-12');
    expect((await c2.read(billsProvider.future))!.first.all.billMonth, '2026-12');
  });
}
