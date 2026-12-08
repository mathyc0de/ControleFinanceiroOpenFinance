// Aba "Resumo" (Pluggy simulada, dados sintéticos).

import 'package:financasync/data/credentials.dart';
import 'package:financasync/features/summary/series_chart.dart';
import 'package:financasync/ui/design.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/memory_credentials_store.dart';
import '../helpers/pluggy_fake.dart';
import '../helpers/pluggy_scenarios.dart';
import '../helpers/test_app.dart';

void main() {
  testWidgets('resumo: gasto do mês, categorias, favorecidos e série com tabela', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store, httpClient: cardsHttp));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.bar_chart));
    await tester.pumpAndSettle();

    // dez/2026: x3 (50) + x4 (100, parcela pendente com data de hoje ou antes); nov: 200 + 100 + 80
    expect(find.text('Gastos até hoje'), findsOneWidget);
    expect(textOf(tester, 'kpiSpent'), 'R\$\u00a0150,00');
    expect(find.text('Novembro inteiro: R\$\u00a0380,00'), findsOneWidget);
    expect(find.textContaining('mês anterior'), findsNothing); // sem a comparação em cada categoria
    expect(tester.widget<AmountTile>(find.byKey(const Key('top-0'))).title, 'Notebook 3/5');
    expect(find.text('Gastos × entradas'), findsOneWidget);

    await tester.tap(find.text('Ver tabela'));
    await tester.pumpAndSettle();
    expect(find.text('out/2026'), findsOneWidget);
    expect(find.text('set/2026'), findsNothing); // antes do primeiro mês com dados: fora, não zero
    final chart = tester.widget<SeriesChart>(find.byType(SeriesChart));
    expect(chart.description, startsWith('Gráfico de gastos e entradas de out/2026 a dez/2026.'));
    expect(find.byWidgetPredicate((w) => w is Semantics && w.properties.label == chart.description), findsOneWidget);

    // as três faturas conferem com o total oficial: a seção nem aparece
    expect(find.text('Faturas que não conferem'), findsNothing);

    // outro mês
    await tester.tap(find.byKey(const Key('summaryMonth')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('nov/2026').last);
    await tester.pumpAndSettle();
    expect(find.text('Gastos no mês'), findsOneWidget);
    expect(textOf(tester, 'kpiSpent'), 'R\$\u00a0380,00');
    expect(find.text('Outubro inteiro: R\$\u00a0300,00'), findsOneWidget);
  });

  testWidgets('fatura que não confere: aparece no Resumo, e a aba Faturas mostra o total do banco', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store, httpClient: mismatchHttp));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.bar_chart));
    await tester.pumpAndSettle();
    expect(find.text('Faturas que não conferem'), findsOneWidget);
    // com 2 cartões, o nome do cartão aparece; só a que não confere é listada
    expect(find.text('dez/2026 · Cartão Outro'), findsOneWidget);
    expect(find.text('diferença de R\$\u00a015,00'), findsOneWidget);
    expect(find.textContaining('dez/2026 · Cartão Exemplo'), findsNothing);

    await tester.tap(find.byIcon(Icons.credit_card));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'billTotal'), 'R\$\u00a0380,00');
    expect(textOf(tester, 'billOfficial'), 'R\$\u00a0395,00');
  });
}
