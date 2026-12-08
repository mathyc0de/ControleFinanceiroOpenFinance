// Providers de infraestrutura: a data de hoje.

import 'package:controle_financeiro/app/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
