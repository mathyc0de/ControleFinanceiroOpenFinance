// Modo demonstração: dados fictícios sem credenciais nem rede; no build normal, desligado.

import 'package:controle_financeiro/app/app.dart';
import 'package:controle_financeiro/app/providers.dart';
import 'package:controle_financeiro/demo/demo.dart';
import 'package:controle_financeiro/demo/memory_credentials_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';

void main() {
  test('no build normal (sem --dart-define=DEMO=true) a demonstração fica desligada', () {
    expect(demoMode, isFalse);
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(demoModeProvider), isFalse);
  });

  testWidgets('build normal sem credenciais: abre a configuração, sem selo', (tester) async {
    tallScreen(tester);
    await tester.pumpWidget(testApp(MemoryCredentialsStore()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('clientId')), findsOneWidget);
    expect(find.text('Demonstração'), findsNothing);
  });

  testWidgets('demonstração: abre com dados fictícios, sem pedir credenciais', (tester) async {
    tallScreen(tester);
    final overrides = await tester.runAsync(() => demoOverrides(clock: () => DateTime.utc(2026, 12, 18, 17, 30)));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...?overrides, deviceAuthProvider.overrideWithValue(FakeAuth())],
        child: const ControleFinanceiroApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('demoBadge')), findsOneWidget);
    expect(find.byKey(const Key('clientId')), findsNothing);
    expect(find.byKey(const Key('remaining')), findsOneWidget); // salário já informado
    expect(find.textContaining('Atualizado hoje'), findsOneWidget);
    expect(find.byKey(const Key('syncWarnings')), findsNothing); // sem avisos
    expect(find.text('Condomínio'), findsWidgets); // recorrente prevista (vence dia 20)
  });
}
