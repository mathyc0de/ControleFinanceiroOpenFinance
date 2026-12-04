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
    clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 4, 15)),
    pluggyClientFactoryProvider.overrideWithValue(
      (c) =>
          PluggyClient(clientId: c.clientId, clientSecret: c.clientSecret, httpClient: fakeHttp, sleep: (_) async {}),
    ),
  ],
  child: const ControleFinanceiroApp(),
);

/// Tela alta, para a lista inteira do mês caber sem rolar.
void tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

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
    expect(find.text('Mês atual · dez/2026'), findsOneWidget);
    expect(find.textContaining('Atualizado em 04/12/2026'), findsOneWidget);
    expect(find.textContaining('· 1 aviso'), findsOneWidget);
    expect(find.text('Informe o salário'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('total'))).data, r'R$ 30,00');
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
    expect(find.textContaining('· 1 aviso'), findsOneWidget);

    await tester.tap(find.byTooltip('Configurar Pluggy'));
    await tester.pumpAndSettle();
    expect(find.text('Já salvo. Deixe em branco para manter.'), findsOneWidget);
    expect(find.text('segredo'), findsNothing);
    expect(find.text(itemA), findsOneWidget);
  });

  testWidgets('puxar para atualizar sincroniza de novo e o log mostra as execuções', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(app(store));
    await tester.pumpAndSettle();
    expect(find.text('Itens do mês: 2 · R\$ 30,00'), findsOneWidget);

    await tester.fling(find.byType(ListView), const Offset(0, 1200), 1000);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Log de sincronização'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sincronizado com avisos'), findsNWidgets(2));
  });

  testWidgets('mês atual: salário, gastos, "Resta no mês", detalhamento e itens', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(app(store));
    await tester.pumpAndSettle();

    expect(find.text('Gastos na conta já feitos'), findsOneWidget);
    expect(find.text('2 Pix/débitos em dez/2026 até hoje'), findsOneWidget);
    expect(find.text('Fatura do cartão — parcelas'), findsOneWidget);
    expect(find.text('Mercado Exemplo'), findsOneWidget);
    expect(find.textContaining('02/12 · Conta · Banco Exemplo'), findsOneWidget);

    // valor inválido: avisa e não fecha
    await tester.tap(find.text('Informe o salário'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('salaryField')), 'abc');
    await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Digite um valor, ex.: 5.000,00'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('salaryField')), '5.000,00');
    await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('remaining'))).data, r'R$ 4.970,00');
    expect(find.text(r'R$ 5.000,00'), findsOneWidget);

    // gasto maior que o salário fica negativo
    await tester.tap(find.byKey(const Key('editSalary')));
    await tester.pumpAndSettle();
    // abre com o valor atual
    expect(tester.widget<TextField>(find.byKey(const Key('salaryField'))).controller!.text, '5.000,00');
    await tester.enterText(find.byKey(const Key('salaryField')), '20');
    await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('remaining'))).data, r'-R$ 10,00');
  });
}
