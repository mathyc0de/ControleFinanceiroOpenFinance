// Aba "Resumo" (Pluggy simulada, dados sintéticos).

import 'package:controle_financeiro/data/credentials.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/memory_credentials_store.dart';
import '../helpers/pluggy_fake.dart';
import '../helpers/pluggy_scenarios.dart';
import '../helpers/test_app.dart';

void main() {
  testWidgets('resumo: KPIs, categorias, favorecidos, série com tabela e conferência', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store, httpClient: cardsHttp));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.bar_chart));
    await tester.pumpAndSettle();

    // dez/2026: x3 (50) + x4 (100, parcela pendente com data de hoje ou antes); nov: 200 + 100 + 80
    expect(textOf(tester, 'kpiSpent'), 'R\$\u00a0150,00');
    expect(textOf(tester, 'kpiPrevious'), 'R\$\u00a0380,00');
    expect(textOf(tester, 'kpiIncome'), 'R\$\u00a00,00');
    expect(find.textContaining('mês anterior R\$\u00a0380,00 · -R\$\u00a0230,00'), findsOneWidget);
    final top = tester.widgetList<ListTile>(find.ancestor(of: find.text('1'), matching: find.byType(ListTile)));
    expect((top.single.title! as Text).data, 'Notebook 3/5');
    expect(find.text('Gastos × entradas — últimos 12 meses'), findsOneWidget);

    await tester.tap(find.text('Ver tabela'));
    await tester.pumpAndSettle();
    expect(find.text('out/2026'), findsOneWidget);

    // conferência: três faturas, todas conferem; com 2 cartões, o nome do cartão aparece
    expect(find.text('dez/2026 · Cartão · Cartão Outro'), findsOneWidget);
    expect(find.textContaining('· confere'), findsNWidgets(3));

    // outro mês
    await tester.tap(find.byKey(const Key('summaryMonth')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('nov/2026').last);
    await tester.pumpAndSettle();
    expect(textOf(tester, 'kpiSpent'), 'R\$\u00a0380,00');
    expect(textOf(tester, 'kpiPrevious'), 'R\$\u00a0300,00');
  });
}
