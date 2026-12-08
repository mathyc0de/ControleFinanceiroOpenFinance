import 'package:financasync/domain/domain.dart';
import 'package:financasync/features/home/app_icon_sync.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

MonthForecast month(double remaining, {double salary = 1000}) => MonthForecast(
  month: '2026-12',
  salary: salary,
  lines: const [],
  total: salary - remaining,
  remaining: remaining,
  cardItems: ItemGroup.of(const []),
  bankItems: ItemGroup.of(const []),
);

void main() {
  test('Android: guarda o nível e só troca ao ir para o segundo plano', () {
    final icon = FakeAppIcon();
    final sync = AppIconSync(icon)..update(month(480));
    expect(icon.levels, isEmpty);
    sync.onBackground();
    expect(icon.levels, [50]);
  });

  test('iOS: troca na hora, e o segundo plano não faz nada', () {
    final icon = FakeAppIcon(changesInBackground: false);
    final sync = AppIconSync(icon)..update(month(960));
    expect(icon.levels, [100]);
    sync.onBackground();
    expect(icon.levels, [100]);
  });

  test('não repete um nível já aplicado', () {
    final icon = FakeAppIcon(changesInBackground: false);
    AppIconSync(icon)
      ..update(month(720))
      ..update(month(760))
      ..update(month(300));
    expect(icon.levels, [75, 25]);
  });

  test('sem salário ou sem mês, o ícone fica como está', () {
    final icon = FakeAppIcon(changesInBackground: false);
    AppIconSync(icon)
      ..update(null)
      ..update(month(500, salary: 0));
    expect(icon.levels, isEmpty);
  });
}
