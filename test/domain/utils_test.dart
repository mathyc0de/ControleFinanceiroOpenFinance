// Datas, dinheiro, ids e categorias (dados sintéticos).
import 'package:controle_financeiro/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixture.dart';

void main() {
  test('mês local usa o fuso de Brasília', () {
    final t = classifyTx(tx('x', 'BANK', '2026-12-01T02:00:00Z', -10));
    expect(t.month, '2026-11'); // 23h do dia 30/11 em Brasília
    expect(todayLocal(DateTime.parse('2026-12-01T02:00:00Z')), '2026-11-30');
    // data sem fuso vale UTC, como no JavaScript
    expect(localDateOf('2026-11-01'), '2026-10-31');
  });

  test('dia de um instante ISO', () {
    expect(isoDay('2026-12-04T10:00:00.000Z'), '2026-12-04');
    expect(isoDay('2026-12'), '2026-12');
    expect(isoDay(''), '');
  });

  test('utilitários', () {
    expect(brl(1234.5), 'R\$\u00a01.234,50');
    expect(brl(-0.5), '-R\$\u00a00,50');
    expect(brl(1234567), 'R\$\u00a01.234.567,00');
    expect(parseBrl('5000'), 5000);
    expect(parseBrl('5.000'), 5000);
    expect(parseBrl('1.234.567'), 1234567);
    expect(parseBrl('5.000,50'), 5000.5);
    expect(parseBrl('5000,5'), 5000.5);
    expect(parseBrl('5000.50'), 5000.5);
    expect(parseBrl(r'R$ 5.000,00'), 5000);
    expect(parseBrl(brl(5000)), 5000); // o espaço não separável do brl()
    expect(parseBrl('1.5'), 1.5);
    for (final bad in ['', 'abc', '-10', '5,000,00', '5.00.0']) {
      expect(parseBrl(bad), isNull, reason: bad);
    }
    expect(round2(1.005), 1.01);
    expect(round2(-1.005), -1.01);
    expect(monthAdd('2026-12', 1), '2027-01');
    expect(monthAdd('2026-01', -1), '2025-12');
    expect(monthAdd('2026-01', -13), '2024-12');
    expect(monthLabel('2026-12'), 'dez/2026');
    final ids = parseItemIds('aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee, abc\naaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee');
    expect(ids, ['aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee', 'abc']);
    expect(invalidItemIds(ids), ['abc']);
    expect(categoryPt(''), 'Sem categoria');
    expect(categoryPt('Algo novo'), 'Algo novo');
  });
}
