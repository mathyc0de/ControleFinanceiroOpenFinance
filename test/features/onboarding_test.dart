// Primeira abertura e configuração das credenciais (Pluggy simulada).

import 'package:controle_financeiro/data/credentials.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/memory_credentials_store.dart';
import '../helpers/pluggy_fake.dart';
import '../helpers/test_app.dart';

void main() {
  testWidgets('primeira abertura: configura, testa a conexão e salva', (tester) async {
    tallScreen(tester); // o guia vem aberto na primeira vez
    final store = MemoryCredentialsStore();
    await tester.pumpWidget(testApp(store));
    await tester.pumpAndSettle();
    expect(find.text('Boas-vindas'), findsOneWidget);
    expect(find.byKey(const Key('welcome')), findsOneWidget);
    expect(find.text('1. Conecte seus bancos no Meu Pluggy'), findsOneWidget); // guia aberto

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
    expect(find.textContaining('a última atualização no Meu Pluggy falhou'), findsOneWidget);
    expect(find.textContaining('ERROR'), findsNothing); // sem códigos na tela
    expect(find.text('Conta · Banco Exemplo'), findsOneWidget);
    expect(await store.load(), isNull); // testar não salva

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect((await store.load())!.clientSecret, 'segredo');
    // a tela inicial sincroniza ao abrir
    expect(find.text('dezembro de 2026'), findsOneWidget); // subtítulo do título grande "Mês atual"
    expect(find.textContaining('Atualizado hoje às'), findsOneWidget);
    expect(find.textContaining('· 1 aviso'), findsOneWidget);
    expect(find.text('Informe o salário'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('total'))).data, 'R\$\u00a030,00');
  });

  testWidgets('secret errado não é salvo', (tester) async {
    tallScreen(tester); // o guia vem aberto na primeira vez
    final store = MemoryCredentialsStore();
    await tester.pumpWidget(testApp(store));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('clientId')), 'id');
    await tester.enterText(find.byKey(const Key('clientSecret')), 'errado');
    await tester.enterText(find.byKey(const Key('itemIds')), itemA);
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Revise as credenciais'), findsOneWidget);
    expect(find.textContaining('HTTP'), findsNothing);
    expect(await store.load(), isNull);
  });

  testWidgets('com credenciais salvas abre a tela inicial; o secret não aparece', (tester) async {
    tallScreen(tester); // o guia vem aberto na primeira vez
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store));
    await tester.pumpAndSettle();
    expect(find.textContaining('· 1 aviso'), findsOneWidget);

    await openSettings(tester, 'settingsCredentials');
    expect(find.text('Credenciais da Pluggy'), findsWidgets);
    expect(find.byKey(const Key('welcome')), findsNothing);
    expect(find.text('Já salvo. Deixe em branco para manter.'), findsOneWidget);
    expect(find.text('segredo'), findsNothing);
    expect(find.text(itemA), findsOneWidget);
  });

  testWidgets('erro inesperado ao salvar (armazenamento seguro) aparece na tela', (tester) async {
    tallScreen(tester); // o guia vem aberto na primeira vez
    await tester.pumpWidget(testApp(_FailingStore()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('clientId')), 'id');
    await tester.enterText(find.byKey(const Key('clientSecret')), 'segredo');
    await tester.enterText(find.byKey(const Key('itemIds')), itemA);
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Não foi possível concluir'), findsOneWidget);
    expect(find.byKey(const Key('clientId')), findsOneWidget); // continua na configuração
  });
}

/// Armazenamento seguro que recusa gravar (ex.: Keystore indisponível).
class _FailingStore extends MemoryCredentialsStore {
  @override
  Future<void> save(Credentials c) async => throw StateError('keystore indisponível');
}
