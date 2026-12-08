// O app montado para os testes de tela: banco em memória, relógio fixo e Pluggy simulada.
import 'package:drift/native.dart';
import 'package:financasync/app/app.dart';
import 'package:financasync/app/providers.dart';
import 'package:financasync/data/app_icon.dart';
import 'package:financasync/data/credentials.dart';
import 'package:financasync/data/db.dart';
import 'package:financasync/data/device_auth.dart';
import 'package:financasync/data/pluggy_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'pluggy_scenarios.dart';

/// Biometria/PIN simulados.
class FakeAuth implements DeviceAuth {
  bool supported = true;
  bool result = true;
  DeviceAuthException? error;
  int calls = 0;

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<bool> authenticate(String reason) async {
    calls++;
    if (error != null) throw error!;
    return result;
  }
}

/// Troca de ícone simulada: anota os níveis pedidos.
class FakeAppIcon implements AppIcon {
  FakeAppIcon({this.changesInBackground = true});

  @override
  final bool changesInBackground;

  final levels = <int>[];

  @override
  Future<void> setLevel(int level) async => levels.add(level);
}

Widget testApp(CredentialsStore store, {http.Client? httpClient, AppDatabase? db, DeviceAuth? auth}) => ProviderScope(
  overrides: [
    databaseProvider.overrideWith((ref) {
      final d = db ?? AppDatabase(NativeDatabase.memory());
      ref.onDispose(d.close);
      return d;
    }),
    deviceAuthProvider.overrideWithValue(auth ?? FakeAuth()),
    appIconProvider.overrideWithValue(FakeAppIcon()),
    credentialsStoreProvider.overrideWithValue(store),
    clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 4, 15)),
    pluggyClientFactoryProvider.overrideWithValue(
      (c) => PluggyClient(
        clientId: c.clientId,
        clientSecret: c.clientSecret,
        httpClient: httpClient ?? fakeHttp,
        sleep: (_) async {},
      ),
    ),
  ],
  child: const FinancaSyncApp(),
);

/// Tela alta, para a lista inteira do mês caber sem rolar.
void tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// O texto do `Text` com a chave dada.
String textOf(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(Key(key))).data!;

/// Abre "Ajustes" pelo botão do topo e, se dado, o item com a chave `item`.
Future<void> openSettings(WidgetTester tester, [String? item]) async {
  await tester.tap(find.byTooltip('Ajustes'));
  await tester.pumpAndSettle();
  if (item != null) {
    await tester.tap(find.byKey(Key(item)));
    await tester.pumpAndSettle();
  }
}
