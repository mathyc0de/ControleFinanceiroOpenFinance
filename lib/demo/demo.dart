/// Modo demonstração (`--dart-define=DEMO=true`): o app abre com dados fictícios, sem
/// pedir credenciais e sem rede. No build normal, `demoMode` é falso e nada disto roda.
library;

import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../app/providers.dart';
import '../data/credentials.dart';
import '../data/db.dart';
import '../data/pluggy_client.dart';
import 'demo_data.dart';
import 'memory_credentials_store.dart';

/// Ligado só com `--dart-define=DEMO=true`.
const bool demoMode = bool.fromEnvironment('DEMO');

/// Os providers do modo demonstração: banco em memória com o salário e as recorrentes,
/// credenciais fictícias e a Pluggy simulada. `clock` fixa a data (prints).
Future<List<Override>> demoOverrides({DateTime Function()? clock}) async {
  final now = clock ?? DateTime.now;
  final db = AppDatabase(NativeDatabase.memory());
  await db.setSalary(demoSalary);
  for (final (name, amount, account, match) in demoRecurrings) {
    await db.addRecurring(name: name, amount: amount, accountId: account, matchText: match);
  }
  return [
    demoModeProvider.overrideWithValue(true),
    databaseProvider.overrideWith((ref) {
      ref.onDispose(db.close);
      return db;
    }),
    credentialsStoreProvider.overrideWithValue(
      MemoryCredentialsStore(const Credentials(clientId: 'demo', clientSecret: 'demo', itemIds: [demoItem])),
    ),
    pluggyClientFactoryProvider.overrideWithValue(
      (c) => PluggyClient(
        clientId: c.clientId,
        clientSecret: c.clientSecret,
        httpClient: demoPluggy(now),
        sleep: (_) async {},
      ),
    ),
    if (clock != null) clockProvider.overrideWithValue(clock),
  ];
}
