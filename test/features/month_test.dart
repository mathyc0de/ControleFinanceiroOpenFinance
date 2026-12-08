// Aba "Mês atual" (Pluggy simulada, dados sintéticos).

import 'package:financasync/data/credentials.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/memory_credentials_store.dart';
import '../helpers/pluggy_fake.dart';
import '../helpers/test_app.dart';

void main() {
  testWidgets('mês atual: salário, "Resta no mês", gastos do mês e Pix/débitos', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store));
    await tester.pumpAndSettle();

    expect(find.text('Pix e débitos'), findsOneWidget); // linha dos gastos do mês
    expect(find.text('Pix e débitos da conta'), findsOneWidget); // a lista
    expect(find.text('2 itens'), findsOneWidget);
    expect(find.text('Parcelas no cartão'), findsOneWidget);
    expect(find.text('Mercado Exemplo'), findsOneWidget);
    expect(find.text('02/12 · Banco Exemplo'), findsOneWidget);
    // a lista da fatura fica só na aba Faturas
    expect(find.text('Fatura do cartão'), findsNothing);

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
    expect(tester.widget<Text>(find.byKey(const Key('remaining'))).data, 'R\$\u00a04.970,00');
    expect(find.text('de R\$\u00a05.000,00 de salário'), findsOneWidget);

    // gasto maior que o salário fica negativo
    await tester.tap(find.byKey(const Key('editSalary')));
    await tester.pumpAndSettle();
    // abre com o valor atual
    expect(tester.widget<TextField>(find.byKey(const Key('salaryField'))).controller!.text, '5.000,00');
    await tester.enterText(find.byKey(const Key('salaryField')), '20');
    await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('remaining'))).data, '-R\$\u00a010,00');
  });

  testWidgets('tocar numa linha do cartão abre a aba Faturas', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('billTotal')).hitTestable(), findsNothing);
    await tester.tap(find.text('Parcelas no cartão'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('billTotal')).hitTestable(), findsOneWidget);
  });
}
