// Sync pela tela: puxar para atualizar, log e avisos no topo das abas (Pluggy simulada).

import 'package:controle_financeiro/data/credentials.dart';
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
    expect(find.text('Conta: Pix e débitos até hoje · 2 · R\$\u00a030,00'), findsOneWidget);

    await tester.fling(find.byType(ListView), const Offset(0, 1200), 1000);
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Atualizado hoje')); // a linha do sync abre o log
    await tester.pumpAndSettle();
    expect(find.textContaining('Sincronizado com avisos'), findsNWidgets(2));
  });

  testWidgets('avisos do sync aparecem no topo das abas', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store));
    await tester.pumpAndSettle();
    expect(find.text('Avisos da última sincronização'), findsOneWidget);
    expect(find.textContaining('Banco Exemplo: a última atualização no Meu Pluggy falhou (ERROR)'), findsOneWidget);
    await tester.tap(find.text('Ver log'));
    await tester.pumpAndSettle();
    expect(find.text('Log de sincronização'), findsOneWidget);
  });

  testWidgets('sem avisos, sem painel; credencial recusada mostra a falha', (tester) async {
    tallScreen(tester);
    final ok = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(ok, httpClient: cardsHttp));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('syncWarnings')), findsNothing);

    final bad = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'errado', itemIds: [itemA]));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(testApp(bad));
    await tester.pumpAndSettle();
    expect(find.text('A sincronização falhou'), findsOneWidget);
    expect(find.textContaining('Confira as credenciais'), findsOneWidget);
  });
}
