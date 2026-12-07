// Recorrentes pela tela (Pluggy simulada, dados sintéticos).

import 'package:controle_financeiro/data/credentials.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/memory_credentials_store.dart';
import '../helpers/pluggy_fake.dart';
import '../helpers/pluggy_scenarios.dart';
import '../helpers/test_app.dart';

void main() {
  Future<void> fillRecurring(
    WidgetTester tester, {
    String? name,
    String? amount,
    String? account,
    String? match,
  }) async {
    if (name != null) await tester.enterText(find.byKey(const Key('recName')), name);
    if (amount != null) await tester.enterText(find.byKey(const Key('recAmount')), amount);
    if (account != null) {
      await tester.tap(find.byKey(const Key('recAccount')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(account).last);
      await tester.pumpAndSettle();
    }
    if (match != null) await tester.enterText(find.byKey(const Key('recMatch')), match);
    await tester.pumpAndSettle();
  }

  double money(String s) => double.parse(s.replaceAll(RegExp(r'[R$\s.]'), '').replaceAll(',', '.'));

  testWidgets('recorrente criada à mão no cartão: prevista na fatura aberta', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store, httpClient: cardsHttp));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.credit_card));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Próxima · jan'));
    await tester.pumpAndSettle();
    final before = money(textOf(tester, 'billTotal'));

    await openSettings(tester, 'settingsRecurrings');
    expect(find.textContaining('Nenhuma recorrente ainda.'), findsOneWidget);
    await tester.tap(find.text('Nova recorrente'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Informe o nome.'), findsOneWidget);

    await fillRecurring(tester, name: 'Streaming', amount: '39,90', account: 'Cartão Outro', match: 'streaming');
    expect(find.text('Nenhuma transação desta conta tem esse texto ainda.'), findsOneWidget);
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Streaming'), findsOneWidget);
    expect(find.text('Cartão Outro · reconhece "streaming"'), findsOneWidget);
    // Recorrentes → Ajustes → tela inicial (o botão "Voltar" vem em português)
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();
    }
    await tester.pumpAndSettle();

    // c2 fecha dia 28: a fatura de jan está aberta e a cobrança ainda não veio
    expect(find.text('Recorrentes previstas'), findsOneWidget);
    expect(find.text('Recorrentes previstas: R\$\u00a039,90'), findsOneWidget);
    expect(find.byKey(const Key('predicted-1')), findsOneWidget);
    expect(money(textOf(tester, 'billTotal')), closeTo(before + 39.9, 0.001));
    // a de dez já fechou: sem prevista
    await tester.tap(find.text('Atual · dez'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('predicted-1')), findsNothing);
  });

  testWidgets('marcar uma transação como recorrente: a real já chegou, então não fica prevista', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store, httpClient: cardsHttp));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.credit_card));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Próxima · jan'));
    await tester.pumpAndSettle();
    final before = textOf(tester, 'billTotal');

    await tester.tap(find.byKey(const Key('item-x3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('markRecurring')));
    await tester.pumpAndSettle();
    // vem preenchido com a transação
    String field(String key) => tester.widget<TextField>(find.byKey(Key(key))).controller!.text;
    expect([field('recName'), field('recAmount'), field('recMatch')], ['Compra x3', '50,00', 'Compra x3']);
    expect(find.text('Cartão Exemplo'), findsOneWidget);
    expect(find.textContaining('Reconhece 1 transação; a última em 02/12: Compra x3'), findsOneWidget);
    await fillRecurring(tester, name: 'Assinatura', amount: '55');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    // a cobrança de jan já está na fatura: vale a real (R$ 50), sem prevista
    expect(find.byKey(const Key('predicted-1')), findsNothing);
    expect(textOf(tester, 'billTotal'), before);
    await tester.tap(find.byKey(const Key('item-x3')));
    await tester.pumpAndSettle();
    expect(find.text('Recorrente: Assinatura'), findsOneWidget);

    // editar e apagar
    await tester.tap(find.byKey(const Key('openRecurring')));
    await tester.pumpAndSettle();
    expect(find.text('Editar recorrente'), findsOneWidget);
    await tester.tap(find.byTooltip('Apagar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Apagar'));
    await tester.pumpAndSettle();
    expect(find.text('Recorrente "Assinatura" apagada.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('item-x3')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('markRecurring')), findsOneWidget);

    // "Desfazer" recria a recorrente
    Navigator.of(tester.element(find.byKey(const Key('markRecurring')))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('item-x3')));
    await tester.pumpAndSettle();
    expect(find.text('Recorrente: Assinatura'), findsOneWidget);
  });

  testWidgets('recorrente na conta: prevista no mês, soma nos gastos e no "Resta no mês"', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'total'), 'R\$\u00a030,00');

    await openSettings(tester, 'settingsRecurrings');
    await tester.tap(find.text('Nova recorrente'));
    await tester.pumpAndSettle();
    await fillRecurring(
      tester,
      name: 'Aluguel',
      amount: '1.200,00',
      account: 'Conta · Banco Exemplo',
      match: 'Aluguel',
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    // Recorrentes → Ajustes → tela inicial (o botão "Voltar" vem em português)
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();
    }
    await tester.pumpAndSettle();

    expect(find.text('Conta — recorrentes previstas'), findsOneWidget);
    expect(find.text('Estimativa'), findsWidgets);
    expect(find.text('Aluguel (R\$\u00a01.200,00); ainda não saíram em dez/2026'), findsOneWidget);
    expect(textOf(tester, 'total'), 'R\$\u00a01.230,00');
    expect(find.text('Conta · Banco Exemplo'), findsOneWidget);
    expect(find.text('Prevista'), findsOneWidget); // selo
  });
}
