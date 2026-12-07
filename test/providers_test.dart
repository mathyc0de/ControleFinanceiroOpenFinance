// Providers com o banco em memória (dados sintéticos).
import 'package:controle_financeiro/data/db.dart';
import 'package:controle_financeiro/domain/domain.dart';
import 'package:controle_financeiro/providers.dart';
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
    final marks = c.read(markActionsProvider);

    await marks.setIgnored((await txs())['p1']!, true);
    expect((await txs()).values.map((t) => t.isIgnored), [true, true]);
    await marks.setIgnored((await txs())['p2']!, false); // desmarca pela outra parcela
    expect((await txs()).values.map((t) => t.isIgnored), [false, false]);
    expect(await db.ignoredKeys(), isEmpty);
  });
}
