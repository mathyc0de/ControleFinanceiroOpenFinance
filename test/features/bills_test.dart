// Aba "Faturas" (Pluggy simulada, dados sintéticos).

import 'package:controle_financeiro/data/credentials.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/memory_credentials_store.dart';
import '../helpers/pluggy_fake.dart';
import '../helpers/pluggy_scenarios.dart';
import '../helpers/test_app.dart';

void main() {
  testWidgets('faturas: atual fechada e próxima aberta, por cartão, oficial e itens', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store, httpClient: cardsHttp));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.credit_card));
    await tester.pumpAndSettle();

    expect(find.text('Fatura atual — vence em dez/2026 (fechada em 01/12)'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Compras que ainda vão entrar (estimativa)'), findsNothing);
    expect(tester.widget<Text>(find.byKey(const Key('billTotal'))).data, 'R\$\u00a0380,00');
    expect(tester.widget<Text>(find.byKey(const Key('billOfficial'))).data, 'R\$\u00a0380,00');
    expect(find.text('Por cartão'), findsOneWidget);
    expect(find.text('Cartão · Cartão Exemplo'), findsOneWidget);
    expect(find.text('fechada em 01/12 · oficial R\$\u00a0300,00'), findsOneWidget);
    expect(find.text('fechada em 28/11 · oficial R\$\u00a080,00'), findsOneWidget);
    expect(find.text('Itens: R\$\u00a0380,00 (3 itens)'), findsOneWidget);
    expect(find.textContaining('parcela 2/5'), findsOneWidget);

    await tester.tap(find.text('Próxima · jan/2027'));
    await tester.pumpAndSettle();
    expect(find.text('Próxima fatura — vence em jan/2027 (aberta, fecha em 01/01)'), findsOneWidget);
    expect(find.text('Total previsto'), findsOneWidget);
    // na próxima, só o lançado + recorrentes: sem estimativa de compras à vista
    expect(find.text('Compras que ainda vão entrar (estimativa)'), findsNothing);
    expect(tester.widget<Text>(find.byKey(const Key('billTotal'))).data, 'R\$\u00a0150,00');
    expect(find.textContaining('outras compras ainda podem entrar'), findsOneWidget);
    expect(find.byKey(const Key('billOfficial')), findsNothing);
    expect(find.text('Itens: R\$\u00a0150,00 (2 itens)'), findsOneWidget);
    expect(find.textContaining('pendente'), findsNothing);
  });

  testWidgets('parcelas que o banco ainda não mandou entram previstas na próxima fatura', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store, httpClient: onlyCurrentParcelHttp));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.credit_card));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('billTotal'))).data, 'R\$\u00a0100,00'); // dez: a real
    expect(find.textContaining('prevista'), findsNothing);

    await tester.tap(find.text('Próxima · jan/2027'));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('billTotal'))).data, 'R\$\u00a0100,00');
    expect(find.text('Notebook 2/10'), findsOneWidget);
    expect(find.text('Prevista'), findsOneWidget); // selo da parcela que o banco ainda não mandou
    expect(find.text('1 parcela; 1 prevista (o banco ainda não mandou)'), findsOneWidget);

    // "Não contar" na prevista vale para a compra inteira
    await tester.tap(find.text('Notebook 2/10'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ignoreSwitch')));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('billTotal'))).data, 'R\$\u00a00,00');
    await tester.tap(find.text('Atual · dez/2026'));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('billTotal'))).data, 'R\$\u00a00,00');
  });
}
