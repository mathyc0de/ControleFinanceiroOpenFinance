// Sync pela tela: puxar para atualizar, log e avisos no topo das abas (Pluggy simulada).

import 'package:financasync/data/credentials.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/memory_credentials_store.dart';
import '../helpers/pluggy_fake.dart';
import '../helpers/pluggy_scenarios.dart';
import '../helpers/test_app.dart';

void main() {
  testWidgets('puxar para atualizar sincroniza de novo e o log mostra as execuções', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store));
    await tester.pumpAndSettle();
    expect(find.text('2 itens'), findsOneWidget);

    await tester.fling(find.byType(ListView), const Offset(0, 1200), 1000);
    await tester.pumpAndSettle();

    // com avisos, a linha do sync continua à vista, e o toque abre o log
    await tester.tap(find.textContaining('Atualizado hoje'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sincronizado com avisos'), findsNWidgets(2));
  });

  testWidgets('avisos do sync aparecem no topo das abas', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store));
    await tester.pumpAndSettle();
    expect(find.text('Avisos da última sincronização'), findsOneWidget);
    expect(find.textContaining('Banco Exemplo: a última atualização no Meu Pluggy falhou;'), findsOneWidget);
    await tester.tap(find.text('Ver histórico'));
    await tester.pumpAndSettle();
    expect(find.text('Histórico de sincronização'), findsOneWidget);
  });

  testWidgets('sem avisos, sem painel; credencial recusada mostra a falha', (tester) async {
    tallScreen(tester);
    final ok = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(ok, httpClient: cardsHttp));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('syncWarnings')), findsNothing);
    // sincronizado hoje e sem avisos: a linha "Atualizado…" nem aparece
    expect(find.textContaining('Atualizado'), findsNothing);

    final bad = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'errado', itemIds: [itemA]));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(testApp(bad));
    await tester.pumpAndSettle();
    expect(find.text('A Pluggy não aceitou as credenciais'), findsOneWidget);
    expect(find.textContaining('Revise as credenciais'), findsOneWidget);
    expect(find.textContaining('HTTP'), findsNothing); // o código fica só no histórico
    // sem dados e sem credencial válida, puxar não adianta: o botão leva às credenciais
    expect(find.byKey(const Key('reviewCredentials')), findsNWidgets(2));
    await tester.tap(find.byKey(const Key('reviewCredentials')).first);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('clientId')), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver histórico'));
    await tester.pumpAndSettle();
    expect(find.textContaining('POST /auth → HTTP 401'), findsOneWidget); // no histórico, sim
  });
}
