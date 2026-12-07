// Tela estreita com a fonte do sistema em 200%: nada estoura e os alvos de toque têm 48 dp.

import 'package:controle_financeiro/data/credentials.dart';
import 'package:controle_financeiro/ui/design.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/memory_credentials_store.dart';
import '../helpers/pluggy_fake.dart';
import '../helpers/pluggy_scenarios.dart';
import '../helpers/test_app.dart';

void main() {
  testWidgets('320 dp com fonte 200%: as abas cabem e os alvos têm 48 dp', (tester) async {
    tester.view.physicalSize = const Size(320, 2400);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store, httpClient: cardsHttp));
    await tester.pumpAndSettle();

    // "Resta no mês": o valor desce para baixo do rótulo em vez de o rótulo quebrar
    final label = tester.getRect(find.text('Salário líquido mensal'));
    expect(label.width, greaterThan(100));

    for (final icon in [Icons.credit_card, Icons.bar_chart, Icons.calendar_month]) {
      await tester.tap(find.byIcon(icon));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byIcon(Icons.credit_card));
    await tester.pumpAndSettle();
    expect(find.text('Atual · dez'), findsOneWidget); // sem o ano, cabe
    expect(tester.getSize(find.byType(Segmented)).height, greaterThanOrEqualTo(48));
    for (final button in tester.widgetList<AppBarAction>(find.byType(AppBarAction))) {
      expect(tester.getSize(find.byWidget(button)).height, greaterThanOrEqualTo(48));
    }
  });
}
