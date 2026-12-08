// Prints do README, com os dados da demonstração, relógio fixo e a fonte Inter.
// Gera docs/screenshots/*.png (390x844 lógicos, 3x). Fora do `flutter test` padrão:
//   flutter test --tags screenshots --run-skipped
@Tags(['screenshots'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:financasync/app/app.dart';
import 'package:financasync/app/providers.dart';
import 'package:financasync/data/db.dart';
import 'package:financasync/demo/demo.dart';
import 'package:financasync/demo/memory_credentials_store.dart';
import 'package:financasync/features/summary/series_chart.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary, debugDisableShadows;
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';

/// 18/12/2026, 14h30 em Brasília.
DateTime _clock() => DateTime.utc(2026, 12, 18, 17, 30);

const _shot = Key('screenshot');

/// Carrega as fontes do app (Inter e os ícones), que os testes trocam por blocos.
Future<void> _loadFonts() async {
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List<Object?>;
  for (final family in manifest.cast<Map<String, Object?>>()) {
    final loader = FontLoader(family['family']! as String);
    for (final font in (family['fonts']! as List<Object?>).cast<Map<String, Object?>>()) {
      loader.addFont(rootBundle.load(font['asset']! as String));
    }
    await loader.load();
  }
}

void _phone(WidgetTester tester, {bool dark = false}) {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 47 * 3, bottom: 34 * 3);
  tester.view.viewPadding = const FakeViewPadding(top: 47 * 3, bottom: 34 * 3);
  tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
}

Future<void> _demo(WidgetTester tester) async {
  final overrides = await tester.runAsync(() => demoOverrides(clock: _clock));
  await tester.pumpWidget(
    RepaintBoundary(
      key: _shot,
      child: ProviderScope(
        overrides: [...?overrides, deviceAuthProvider.overrideWithValue(FakeAuth())],
        child: const FinancaSyncApp(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Repinta tudo (depois de mudar `debugDisableShadows`).
void _repaintAll(WidgetTester tester) {
  void mark(Element e) {
    e.renderObject?.markNeedsPaint();
    e.visitChildren(mark);
  }

  tester.binding.rootElement!.visitChildren(mark);
}

Future<void> _save(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  // sombras com desfoque, como no aparelho (os testes desenham sem); volta ao fim
  debugDisableShadows = false;
  addTearDown(() => debugDisableShadows = true);
  _repaintAll(tester);
  await tester.pump();
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_shot));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    File('docs/screenshots/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
  debugDisableShadows = true;
}

Future<void> _tab(WidgetTester tester, IconData icon) async {
  await tester.tap(find.byIcon(icon));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('mes-atual', (tester) async {
    _phone(tester);
    await _demo(tester);
    await _save(tester, 'mes-atual');
  });

  testWidgets('faturas', (tester) async {
    _phone(tester);
    await _demo(tester);
    await _tab(tester, Icons.credit_card);
    await _save(tester, 'faturas');
  });

  testWidgets('resumo', (tester) async {
    _phone(tester);
    await _demo(tester);
    await _tab(tester, Icons.bar_chart);
    await _save(tester, 'resumo');
  });

  testWidgets('resumo-grafico', (tester) async {
    _phone(tester, dark: true);
    await _demo(tester);
    await _tab(tester, Icons.bar_chart);
    final header = find.text('Gastos × entradas');
    await tester.scrollUntilVisible(header, 300, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    // o cabeçalho logo abaixo da barra de cima
    await tester.drag(find.byType(SeriesChart), Offset(0, 130 - tester.getTopLeft(header).dy));
    await _save(tester, 'resumo-grafico');
  });

  testWidgets('folha-nao-contar', (tester) async {
    _phone(tester);
    await _demo(tester);
    // uma compra do cartão: a lista dela fica na aba Faturas
    await tester.tap(find.byIcon(Icons.credit_card));
    await tester.pumpAndSettle();
    final item = find.text('Restaurante Sabor Caseiro');
    await tester.scrollUntilVisible(item, 300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    // longe das barras de cima e de baixo, que cobrem o toque
    await tester.drag(find.byType(Scrollable).first, Offset(0, 400 - tester.getCenter(item.first).dy));
    await tester.pumpAndSettle();
    await tester.tap(item.first);
    await _save(tester, 'folha-nao-contar');
  });

  testWidgets('primeira-abertura', (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      RepaintBoundary(
        key: _shot,
        child: ProviderScope(
          overrides: [
            clockProvider.overrideWithValue(_clock),
            credentialsStoreProvider.overrideWithValue(MemoryCredentialsStore()),
            databaseProvider.overrideWith((ref) {
              final db = AppDatabase(NativeDatabase.memory());
              ref.onDispose(db.close);
              return db;
            }),
          ],
          child: const FinancaSyncApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _save(tester, 'primeira-abertura');
  });
}
