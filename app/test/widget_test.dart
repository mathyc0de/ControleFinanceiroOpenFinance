import 'dart:convert';

import 'package:controle_financeiro/data/credentials.dart';
import 'package:controle_financeiro/data/db.dart';
import 'package:controle_financeiro/data/pluggy_client.dart';
import 'package:controle_financeiro/main.dart';
import 'package:controle_financeiro/providers.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const itemA = 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee';

http.Response json(Object body, [int status = 200]) => http.Response.bytes(utf8.encode(jsonEncode(body)), status);

final fakeHttp = MockClient((req) async {
  switch (req.url.path) {
    case '/auth':
      final ok = (jsonDecode(req.body) as Map<String, Object?>)['clientSecret'] == 'segredo';
      return ok ? json({'apiKey': 'k'}) : json({'message': 'invalid'}, 401);
    case '/items/$itemA':
      return json({'id': itemA, 'status': 'OUTDATED', 'executionStatus': 'ERROR'});
    case '/accounts':
      return json({
        'results': [
          {'id': 'a1', 'name': 'Banco Exemplo - IP', 'type': 'BANK'},
        ],
      });
    case '/v2/transactions':
      return json({
        'results': [
          {'id': 't1', 'date': '2026-12-01T12:00:00.000Z', 'description': 'Loja Exemplo', 'amount': -10},
          {'id': 't2', 'date': '2026-12-02T12:00:00.000Z', 'description': 'Mercado Exemplo', 'amount': -20},
        ],
      });
  }
  return json({'message': 'not found'}, 404);
});

Widget app(CredentialsStore store) => ProviderScope(
  overrides: [
    databaseProvider.overrideWith((ref) {
      final db = AppDatabase(NativeDatabase.memory());
      ref.onDispose(db.close);
      return db;
    }),
    credentialsStoreProvider.overrideWithValue(store),
    pluggyClientFactoryProvider.overrideWithValue(
      (c) =>
          PluggyClient(clientId: c.clientId, clientSecret: c.clientSecret, httpClient: fakeHttp, sleep: (_) async {}),
    ),
  ],
  child: const ControleFinanceiroApp(),
);

void main() {
  testWidgets('primeira abertura: configura, testa a conexão e salva', (tester) async {
    final store = MemoryCredentialsStore();
    await tester.pumpWidget(app(store));
    await tester.pumpAndSettle();
    expect(find.text('Configurar Pluggy'), findsOneWidget);

    // validação local
    await tester.tap(find.text('Testar conexão'));
    await tester.pumpAndSettle();
    expect(find.text('Informe o Client ID.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('clientId')), 'id');
    await tester.enterText(find.byKey(const Key('clientSecret')), 'segredo');
    await tester.enterText(find.byKey(const Key('itemIds')), itemA);
    await tester.tap(find.text('Testar conexão'));
    await tester.pumpAndSettle();
    expect(find.text('Banco Exemplo'), findsOneWidget);
    expect(find.textContaining('falhou (ERROR)'), findsOneWidget);
    expect(find.text('Conta · Banco Exemplo'), findsOneWidget);
    expect(await store.load(), isNull); // testar não salva

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect((await store.load())!.clientSecret, 'segredo');
    // a tela inicial sincroniza ao abrir
    expect(find.text('Sincronizado com avisos: 2 transações de 1 contas.'), findsOneWidget);
    expect(find.textContaining('falhou (ERROR)'), findsOneWidget);
    expect(find.text('2 transações · 1 contas · 0 faturas'), findsOneWidget);
  });

  testWidgets('secret errado não é salvo', (tester) async {
    final store = MemoryCredentialsStore();
    await tester.pumpWidget(app(store));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('clientId')), 'id');
    await tester.enterText(find.byKey(const Key('clientSecret')), 'errado');
    await tester.enterText(find.byKey(const Key('itemIds')), itemA);
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Confira as credenciais'), findsOneWidget);
    expect(await store.load(), isNull);
  });

  testWidgets('com credenciais salvas abre a tela inicial; o secret não aparece', (tester) async {
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(app(store));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sincronizado com avisos'), findsOneWidget);

    await tester.tap(find.byTooltip('Configurar Pluggy'));
    await tester.pumpAndSettle();
    expect(find.text('Já salvo. Deixe em branco para manter.'), findsOneWidget);
    expect(find.text('segredo'), findsNothing);
    expect(find.text(itemA), findsOneWidget);
  });

  testWidgets('puxar para atualizar sincroniza de novo e o log mostra as execuções', (tester) async {
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(app(store));
    await tester.pumpAndSettle();
    expect(find.text('2 transações · 1 contas · 0 faturas'), findsOneWidget);

    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Log de sincronização'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sincronizado com avisos'), findsNWidgets(2));
  });
}
