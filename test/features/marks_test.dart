// "Não contar" pela tela (Pluggy simulada, dados sintéticos).

import 'package:controle_financeiro/data/credentials.dart';
import 'package:controle_financeiro/data/db.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/memory_credentials_store.dart';
import '../helpers/pluggy_fake.dart';
import '../helpers/pluggy_scenarios.dart';
import '../helpers/test_app.dart';

void main() {
  Future<void> toggle(WidgetTester tester, String id) async {
    await tester.tap(find.byKey(Key('item-$id')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ignoreSwitch')));
    await tester.pumpAndSettle();
  }

  testWidgets('"Não contar" num Pix: sai dos gastos, fica riscado e sobrevive ao sync', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'total'), 'R\$\u00a030,00');

    await tester.tap(find.byKey(const Key('item-t2')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Vale só para este item.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ignoreSwitch')));
    await tester.pumpAndSettle();

    expect(textOf(tester, 'total'), 'R\$\u00a010,00');
    expect(
      find.text('Conta: Pix e débitos até hoje · 1 · R\$\u00a010,00 (+ R\$\u00a020,00 em "Não contar")'),
      findsOneWidget,
    );
    final title = tester.widget<Text>(
      find.descendant(of: find.byKey(const Key('item-t2')), matching: find.text('Mercado Exemplo')),
    );
    expect(title.style?.decoration, TextDecoration.lineThrough);

    // sincroniza de novo: a marcação continua
    await tester.fling(find.byType(ListView).first, const Offset(0, 1200), 1000);
    await tester.pumpAndSettle();
    expect(textOf(tester, 'total'), 'R\$\u00a010,00');

    await toggle(tester, 't2'); // desmarca
    expect(textOf(tester, 'total'), 'R\$\u00a030,00');

    // "Desfazer" no aviso volta a marcação
    expect(find.text('"Mercado Exemplo" volta a contar.'), findsOneWidget);
    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'total'), 'R\$\u00a010,00');
  });

  testWidgets('marcar "Não contar" não volta a lista para o topo', (tester) async {
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('item-t2')), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    ScrollPosition position() => tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    final before = position().pixels;
    expect(before, greaterThan(0));

    await tester.tap(find.byKey(const Key('item-t2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ignoreSwitch')));
    // a lista continua na tela enquanto recalcula (o banco em memória é rápido demais para o
    // estado "carregando" aparecer aqui; ver o teste de shownValue)
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byKey(const Key('item-t2')), findsOneWidget);
    }
    await tester.pumpAndSettle();
    expect(find.text('Não conta'), findsOneWidget);
    expect(position().pixels, before);
  });

  testWidgets('"Não contar" numa parcela tira a compra inteira das faturas', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store, httpClient: cardsHttp));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.credit_card));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'billTotal'), 'R\$\u00a0380,00');

    await tester.tap(find.byKey(const Key('item-x2')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Vale para todas as parcelas desta compra'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ignoreSwitch')));
    await tester.pumpAndSettle();

    expect(textOf(tester, 'billTotal'), 'R\$\u00a0280,00');
    expect(textOf(tester, 'billOfficial'), 'R\$\u00a0380,00'); // o oficial do banco não muda
    expect(find.text('"Não contar" (fora do total)'), findsOneWidget);
    expect(find.text('Itens: R\$\u00a0280,00 (2 itens)'), findsOneWidget);

    // a parcela 3/5 da mesma compra, na próxima fatura, também sai
    await tester.tap(find.text('Próxima · jan'));
    await tester.pumpAndSettle();
    expect(find.text('Itens: R\$\u00a050,00 (1 item)'), findsOneWidget);
    expect(find.textContaining('parcela 3/5'), findsOneWidget);
    expect(find.text('Não conta'), findsOneWidget); // selo, não texto na linha
  });

  testWidgets('erro ao gravar a marcação fecha a folha e avisa, sem mudar os totais', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store, db: _MarksFailDb()));
    await tester.pumpAndSettle();
    await toggle(tester, 't2');
    expect(find.byKey(const Key('ignoreSwitch')), findsNothing);
    expect(find.textContaining('Não foi possível salvar a marcação'), findsOneWidget);
    expect(textOf(tester, 'total'), 'R\$\u00a030,00');
  });
}

/// Banco em que gravar as marcações falha.
class _MarksFailDb extends AppDatabase {
  _MarksFailDb() : super(NativeDatabase.memory());

  @override
  Future<void> setIgnored(String key, bool ignored, {DateTime? at}) async => throw StateError('disco cheio');
}
