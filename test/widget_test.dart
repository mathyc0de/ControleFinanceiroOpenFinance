import 'dart:async';
import 'dart:convert';

import 'package:controle_financeiro/data/credentials.dart';
import 'package:controle_financeiro/data/db.dart';
import 'package:controle_financeiro/data/device_auth.dart';
import 'package:controle_financeiro/data/pluggy_client.dart';
import 'package:controle_financeiro/main.dart';
import 'package:controle_financeiro/providers.dart';
import 'package:controle_financeiro/ui/widgets.dart' show shownValue;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/memory_credentials_store.dart';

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

Map<String, Object?> cardTx(String id, String date, num amount, String bill, {int? inst, int? total, String? pd}) => {
  'id': id,
  'date': '${date}T15:00:00.000Z',
  'description': inst == null ? 'Compra $id' : 'Notebook $inst/$total',
  'amount': amount,
  'creditCardMetadata': {
    'paymentType': inst == null ? 'SINGLE' : 'INSTALLMENT',
    'billForecastDate': bill,
    'installmentNumber': ?inst,
    'totalInstallments': ?total,
    'purchaseDate': ?pd,
  },
};

Map<String, Object?> bill(String id, String due, String closing, num total) => {
  'id': id,
  'dueDate': '${due}T00:00:00.000Z',
  'billClosingDate': '${closing}T00:00:00.000Z',
  'totalAmount': total,
};

/// Dois cartões: c1 fecha dia 1 e vence dia 8; c2 fecha dia 28 e vence dia 5.
final cardsHttp = MockClient((req) async {
  final account = req.url.queryParameters['accountId'];
  switch (req.url.path) {
    case '/auth':
      return json({'apiKey': 'k'});
    case '/items/$itemA':
      return json({'id': itemA, 'status': 'UPDATED', 'lastUpdatedAt': '2026-12-04T10:00:00.000Z'});
    case '/accounts':
      return json({
        'results': [
          {'id': 'c1', 'name': 'Cartão Exemplo', 'type': 'CREDIT'},
          {'id': 'c2', 'name': 'Cartão Outro', 'type': 'CREDIT'},
        ],
      });
    case '/v2/transactions':
      return json({
        'results': account == 'c1'
            ? [
                cardTx('y1', '2026-10-15', 300, '2026-11'),
                cardTx('x1', '2026-11-15', 200, '2026-12'),
                cardTx('x2', '2026-11-20', 100, '2026-12', inst: 2, total: 5),
                cardTx('x3', '2026-12-02', 50, '2027-01'),
                cardTx('x4', '2026-12-02', 100, '2027-01', inst: 3, total: 5),
              ]
            : [cardTx('z1', '2026-11-25', 80, '2026-12')],
      });
    case '/bills':
      return json({
        'results': account == 'c1'
            ? [bill('f1', '2026-11-08', '2026-11-01', 300), bill('f2', '2026-12-08', '2026-12-01', 300)]
            : [bill('g1', '2026-12-05', '2026-11-28', 80)],
      });
  }
  return json({'message': 'not found'}, 404);
});

/// Um cartão de banco que só manda cada parcela quando ela entra na fatura: a 1/10 de
/// uma compra na fatura de dez (fechada em 04/12); as outras ainda não vieram.
final onlyCurrentParcelHttp = MockClient((req) async {
  switch (req.url.path) {
    case '/auth':
      return json({'apiKey': 'k'});
    case '/items/$itemA':
      return json({'id': itemA, 'status': 'UPDATED', 'lastUpdatedAt': '2026-12-04T10:00:00.000Z'});
    case '/accounts':
      return json({
        'results': [
          {'id': 'c1', 'name': 'Cartão Exemplo', 'type': 'CREDIT'},
        ],
      });
    case '/v2/transactions':
      return json({
        'results': [cardTx('n1', '2026-11-18', 100, '2026-12', inst: 1, total: 10, pd: '2026-11-18T15:00:00.000Z')],
      });
    case '/bills':
      return json({
        'results': [bill('f1', '2026-11-08', '2026-11-01', 0), bill('f2', '2026-12-08', '2026-12-01', 100)],
      });
  }
  return json({'message': 'not found'}, 404);
});

/// Biometria/PIN simulados.
class FakeAuth implements DeviceAuth {
  bool supported = true;
  bool result = true;
  DeviceAuthException? error;
  int calls = 0;

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<bool> authenticate(String reason) async {
    calls++;
    if (error != null) throw error!;
    return result;
  }
}

Widget app(CredentialsStore store, {http.Client? httpClient, AppDatabase? db, DeviceAuth? auth}) => ProviderScope(
  overrides: [
    databaseProvider.overrideWith((ref) {
      final d = db ?? AppDatabase(NativeDatabase.memory());
      ref.onDispose(d.close);
      return d;
    }),
    deviceAuthProvider.overrideWithValue(auth ?? FakeAuth()),
    credentialsStoreProvider.overrideWithValue(store),
    clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 4, 15)),
    pluggyClientFactoryProvider.overrideWithValue(
      (c) => PluggyClient(
        clientId: c.clientId,
        clientSecret: c.clientSecret,
        httpClient: httpClient ?? fakeHttp,
        sleep: (_) async {},
      ),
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

class _Source extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

void main() {
  testWidgets('a data de hoje vira sozinha à meia-noite de Brasília', (tester) async {
    var now = DateTime.utc(2026, 12, 1, 2, 59); // 30/11, 23:59 em Brasília
    final c = ProviderContainer(overrides: [clockProvider.overrideWithValue(() => now)]);
    final sub = c.listen(todayProvider, (_, _) {});
    expect(c.read(todayProvider), '2026-11-30');
    now = DateTime.utc(2026, 12, 1, 3, 0, 2);
    await tester.pump(const Duration(minutes: 1, seconds: 2));
    expect(c.read(todayProvider), '2026-12-01');
    sub.close();
    c.dispose(); // cancela o timer da próxima meia-noite
  });

  test('shownValue: ao recarregar mostra o valor anterior; com erro, nada', () async {
    var gate = Completer<int>();
    final source = NotifierProvider<_Source, int>(_Source.new);
    final derived = FutureProvider<int>((ref) {
      ref.watch(source);
      return gate.future;
    });
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.listen(derived, (_, _) {});
    gate.complete(1);
    await c.read(derived.future);
    expect(shownValue(c.read(derived)), 1);

    gate = Completer<int>();
    c.read(source.notifier).bump(); // dependência mudou: recalcula
    final reloading = c.read(derived);
    expect(reloading.isLoading, isTrue);
    expect(shownValue(reloading), 1);

    final failing = FutureProvider<int>((ref) async => throw StateError('falhou'));
    c.listen(failing, (_, _) {});
    await c.read(failing.future).then((_) {}, onError: (_) {});
    expect(c.read(failing).hasError, isTrue);
    expect(shownValue(c.read(failing)), isNull);
  });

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
    expect(find.text('dezembro de 2026'), findsOneWidget); // subtítulo do título grande "Mês atual"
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
    expect(find.text('Conta: Pix e débitos até hoje · 2 · R\$ 30,00'), findsOneWidget);

    await tester.fling(find.byType(ListView), const Offset(0, 1200), 1000);
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Atualizado em')); // a linha do sync abre o log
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

  testWidgets('faturas: atual fechada e próxima aberta, por cartão, oficial e itens', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(app(store, httpClient: cardsHttp));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.credit_card));
    await tester.pumpAndSettle();

    expect(find.text('Fatura atual — vence em dez/2026 (fechada em 01/12)'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Compras que ainda vão entrar (estimativa)'), findsNothing);
    expect(tester.widget<Text>(find.byKey(const Key('billTotal'))).data, r'R$ 380,00');
    expect(tester.widget<Text>(find.byKey(const Key('billOfficial'))).data, r'R$ 380,00');
    expect(find.text('Por cartão'), findsOneWidget);
    expect(find.text('Cartão · Cartão Exemplo'), findsOneWidget);
    expect(find.text('fechada em 01/12 · oficial R\$ 300,00'), findsOneWidget);
    expect(find.text('fechada em 28/11 · oficial R\$ 80,00'), findsOneWidget);
    expect(find.text('Itens: R\$ 380,00 (3 itens)'), findsOneWidget);
    expect(find.textContaining('parcela 2/5'), findsOneWidget);

    await tester.tap(find.text('Próxima · jan/2027'));
    await tester.pumpAndSettle();
    expect(find.text('Próxima fatura — vence em jan/2027 (aberta, fecha em 01/01)'), findsOneWidget);
    expect(find.text('Total previsto'), findsOneWidget);
    // na próxima, só o lançado + recorrentes: sem estimativa de compras à vista
    expect(find.text('Compras que ainda vão entrar (estimativa)'), findsNothing);
    expect(tester.widget<Text>(find.byKey(const Key('billTotal'))).data, r'R$ 150,00');
    expect(find.textContaining('outras compras ainda podem entrar'), findsOneWidget);
    expect(find.byKey(const Key('billOfficial')), findsNothing);
    expect(find.text('Itens: R\$ 150,00 (2 itens)'), findsOneWidget);
    expect(find.textContaining('pendente'), findsNothing);
  });

  Future<void> toggle(WidgetTester tester, String id) async {
    await tester.tap(find.byKey(Key('item-$id')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ignoreSwitch')));
    await tester.pumpAndSettle();
  }

  String textOf(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(Key(key))).data!;

  testWidgets('"Não contar" num Pix: sai dos gastos, fica riscado e sobrevive ao sync', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(app(store));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'total'), r'R$ 30,00');

    await tester.tap(find.byKey(const Key('item-t2')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Vale só para este item.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ignoreSwitch')));
    await tester.pumpAndSettle();

    expect(textOf(tester, 'total'), r'R$ 10,00');
    expect(find.text('Conta: Pix e débitos até hoje · 1 · R\$ 10,00 (+ R\$ 20,00 em "Não contar")'), findsOneWidget);
    final title = tester.widget<Text>(
      find.descendant(of: find.byKey(const Key('item-t2')), matching: find.text('Mercado Exemplo')),
    );
    expect(title.style?.decoration, TextDecoration.lineThrough);

    // sincroniza de novo: a marcação continua
    await tester.fling(find.byType(ListView).first, const Offset(0, 1200), 1000);
    await tester.pumpAndSettle();
    expect(textOf(tester, 'total'), r'R$ 10,00');

    await toggle(tester, 't2'); // desmarca
    expect(textOf(tester, 'total'), r'R$ 30,00');
  });

  testWidgets('marcar "Não contar" não volta a lista para o topo', (tester) async {
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(app(store));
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
    await tester.pumpWidget(app(store, httpClient: cardsHttp));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.credit_card));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'billTotal'), r'R$ 380,00');

    await tester.tap(find.byKey(const Key('item-x2')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Vale para todas as parcelas desta compra'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ignoreSwitch')));
    await tester.pumpAndSettle();

    expect(textOf(tester, 'billTotal'), r'R$ 280,00');
    expect(textOf(tester, 'billOfficial'), r'R$ 380,00'); // o oficial do banco não muda
    expect(find.text('"Não contar" (fora do total)'), findsOneWidget);
    expect(find.text('Itens: R\$ 280,00 (2 itens)'), findsOneWidget);

    // a parcela 3/5 da mesma compra, na próxima fatura, também sai
    await tester.tap(find.text('Próxima · jan/2027'));
    await tester.pumpAndSettle();
    expect(find.text('Itens: R\$ 50,00 (1 item)'), findsOneWidget);
    expect(find.textContaining('parcela 3/5'), findsOneWidget);
    expect(find.text('Não conta'), findsOneWidget); // selo, não texto na linha
  });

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
    await tester.pumpWidget(app(store, httpClient: cardsHttp));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.credit_card));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Próxima · jan/2027'));
    await tester.pumpAndSettle();
    final before = money(textOf(tester, 'billTotal'));

    await tester.tap(find.byTooltip('Recorrentes'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nenhuma recorrente ainda.'), findsOneWidget);
    await tester.tap(find.text('Nova recorrente'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Informe o nome.'), findsOneWidget);

    await fillRecurring(
      tester,
      name: 'Streaming',
      amount: '39,90',
      account: 'Cartão · Cartão Outro',
      match: 'streaming',
    );
    expect(find.text('Nenhuma transação desta conta tem esse texto ainda.'), findsOneWidget);
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Streaming'), findsOneWidget);
    expect(find.text('Cartão · Cartão Outro · reconhece "streaming"'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // c2 fecha dia 28: a fatura de jan está aberta e a cobrança ainda não veio
    expect(find.text('Recorrentes previstas'), findsOneWidget);
    expect(find.text('Recorrentes previstas: R\$ 39,90'), findsOneWidget);
    expect(find.byKey(const Key('predicted-1')), findsOneWidget);
    expect(money(textOf(tester, 'billTotal')), closeTo(before + 39.9, 0.001));
    // a de dez já fechou: sem prevista
    await tester.tap(find.text('Atual · dez/2026'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('predicted-1')), findsNothing);
  });

  testWidgets('marcar uma transação como recorrente: a real já chegou, então não fica prevista', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(app(store, httpClient: cardsHttp));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.credit_card));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Próxima · jan/2027'));
    await tester.pumpAndSettle();
    final before = textOf(tester, 'billTotal');

    await tester.tap(find.byKey(const Key('item-x3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('markRecurring')));
    await tester.pumpAndSettle();
    // vem preenchido com a transação
    String field(String key) => tester.widget<TextField>(find.byKey(Key(key))).controller!.text;
    expect([field('recName'), field('recAmount'), field('recMatch')], ['Compra x3', '50,00', 'Compra x3']);
    expect(find.text('Cartão · Cartão Exemplo'), findsOneWidget);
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
    await tester.tap(find.byKey(const Key('item-x3')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('markRecurring')), findsOneWidget);
  });

  testWidgets('recorrente na conta: prevista no mês, soma nos gastos e no "Resta no mês"', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(app(store));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'total'), r'R$ 30,00');

    await tester.tap(find.byTooltip('Recorrentes'));
    await tester.pumpAndSettle();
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
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Conta — recorrentes previstas (estimativa)'), findsOneWidget);
    expect(find.text('Aluguel (R\$ 1.200,00); ainda não saíram em dez/2026'), findsOneWidget);
    expect(textOf(tester, 'total'), r'R$ 1.230,00');
    expect(find.text('Conta · Banco Exemplo'), findsOneWidget);
    expect(find.text('Prevista'), findsOneWidget); // selo
  });

  testWidgets('resumo: KPIs, categorias, favorecidos, série com tabela e conferência', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(app(store, httpClient: cardsHttp));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.bar_chart));
    await tester.pumpAndSettle();

    // dez/2026: x3 (50) + x4 (100, parcela pendente com data de hoje ou antes); nov: 200 + 100 + 80
    expect(textOf(tester, 'kpiSpent'), r'R$ 150,00');
    expect(textOf(tester, 'kpiPrevious'), r'R$ 380,00');
    expect(textOf(tester, 'kpiIncome'), r'R$ 0,00');
    expect(find.textContaining('mês anterior R\$ 380,00 · -R\$ 230,00'), findsOneWidget);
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
    expect(textOf(tester, 'kpiSpent'), r'R$ 380,00');
    expect(textOf(tester, 'kpiPrevious'), r'R$ 300,00');
  });

  testWidgets('avisos do sync aparecem no topo das abas', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(app(store));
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
    await tester.pumpWidget(app(ok, httpClient: cardsHttp));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('syncWarnings')), findsNothing);

    final bad = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'errado', itemIds: [itemA]));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app(bad));
    await tester.pumpAndSettle();
    expect(find.text('A sincronização falhou'), findsOneWidget);
    expect(find.textContaining('Confira as credenciais'), findsOneWidget);
  });

  Future<void> background(WidgetTester tester) async {
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
  }

  Future<void> foreground(WidgetTester tester) async {
    for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
  }

  testWidgets('bloqueio: liga nas configurações, trava ao ir para o segundo plano e destrava', (tester) async {
    tallScreen(tester);
    final auth = FakeAuth();
    final db = AppDatabase(NativeDatabase.memory());
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(app(store, db: db, auth: auth));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lockScreen')), findsNothing); // desligado por padrão
    await background(tester);
    await foreground(tester);
    expect(find.byKey(const Key('lockScreen')), findsNothing);
    expect(auth.calls, 0);

    await tester.tap(find.byTooltip('Configurar Pluggy'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lockSwitch')));
    await tester.pumpAndSettle();
    expect(auth.calls, 1); // confirma antes de ligar
    expect(await db.lockEnabled(), isTrue);

    // inativo (seletor de apps): cobre o conteúdo, sem pedir nada se voltar direto
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.byKey(const Key('privacyCover')), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('privacyCover')), findsNothing);
    expect(auth.calls, 1);

    await background(tester);
    auth.result = false; // na volta, cancelou: continua travado
    await foreground(tester);
    expect(auth.calls, 2);
    expect(find.byKey(const Key('lockScreen')), findsOneWidget);
    expect(find.text('Configurar Pluggy'), findsNothing); // a tela de baixo some

    auth.result = true;
    await tester.tap(find.text('Desbloquear'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lockScreen')), findsNothing);
    expect(find.text('Configurar Pluggy'), findsOneWidget); // volta para onde estava

    // desligar não pede autenticação
    await tester.tap(find.byKey(const Key('lockSwitch')));
    await tester.pumpAndSettle();
    expect(auth.calls, 3);
    expect(await db.lockEnabled(), isFalse);
  });

  testWidgets('bloqueio ligado: pede ao abrir; erro aparece na tela', (tester) async {
    tallScreen(tester);
    final auth = FakeAuth()..error = DeviceAuthException('Muitas tentativas.');
    final db = AppDatabase(NativeDatabase.memory());
    await db.setLockEnabled(true);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(app(store, db: db, auth: auth));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lockScreen')), findsOneWidget);
    expect(find.text('Muitas tentativas.'), findsOneWidget);
    expect(find.textContaining('Mês atual'), findsNothing);

    auth.error = null;
    await tester.tap(find.text('Desbloquear'));
    await tester.pumpAndSettle();
    expect(find.text('dezembro de 2026'), findsOneWidget);
  });

  testWidgets('bloqueio: erro ao ler a preferência trava o app (não abre sem desbloquear)', (tester) async {
    tallScreen(tester);
    final auth = FakeAuth()..result = false;
    final db = _LockReadFailsDb();
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(app(store, db: db, auth: auth));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lockScreen')), findsOneWidget);
    expect(find.text('dezembro de 2026'), findsNothing);
    expect(auth.calls, 1);

    auth.result = true;
    await tester.tap(find.text('Desbloquear'));
    await tester.pumpAndSettle();
    expect(find.text('dezembro de 2026'), findsOneWidget);

    // sem biometria nem PIN no aparelho não há como proteger: libera
    await tester.pumpWidget(const SizedBox());
    final noAuth = FakeAuth()..supported = false;
    await tester.pumpWidget(app(store, db: _LockReadFailsDb(), auth: noAuth));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lockScreen')), findsNothing);
    expect(find.text('dezembro de 2026'), findsOneWidget);
  });

  testWidgets('aparelho sem biometria nem PIN: não liga o bloqueio', (tester) async {
    tallScreen(tester);
    final auth = FakeAuth()..supported = false;
    final db = AppDatabase(NativeDatabase.memory());
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(app(store, db: db, auth: auth));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Configurar Pluggy'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lockSwitch')));
    await tester.pumpAndSettle();
    expect(find.textContaining('não tem biometria nem PIN'), findsOneWidget);
    expect(await db.lockEnabled(), isFalse);
    expect(auth.calls, 0);
  });

  testWidgets('parcelas que o banco ainda não mandou entram previstas na próxima fatura', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(app(store, httpClient: onlyCurrentParcelHttp));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.credit_card));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('billTotal'))).data, r'R$ 100,00'); // dez: a real
    expect(find.textContaining('prevista'), findsNothing);

    await tester.tap(find.text('Próxima · jan/2027'));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('billTotal'))).data, r'R$ 100,00');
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
    expect(tester.widget<Text>(find.byKey(const Key('billTotal'))).data, r'R$ 0,00');
    await tester.tap(find.text('Atual · dez/2026'));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('billTotal'))).data, r'R$ 0,00');
  });
}

/// Banco em que ler a preferência do bloqueio falha.
class _LockReadFailsDb extends AppDatabase {
  _LockReadFailsDb() : super(NativeDatabase.memory());

  @override
  Future<bool> lockEnabled() async => throw StateError('falha ao ler');
}
