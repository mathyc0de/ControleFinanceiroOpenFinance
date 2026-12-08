import 'package:financasync/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

int? level(double remaining) => iconLevelFor(remaining: remaining, salary: 1000);

void main() {
  test('cada nível vale a partir de 5 pontos abaixo dele', () {
    expect(level(1000), 100);
    expect(level(950), 100);
    expect(level(949.99), 75);
    expect(level(750), 75);
    expect(level(700), 75);
    expect(level(699.99), 50);
    expect(level(450), 50);
    expect(level(449.99), 25);
    expect(level(200), 25);
  });

  test('sem nada restando ou no negativo, o anel fica no menor nível', () {
    expect(level(0), 25);
    expect(level(-300), 25);
  });

  test('restando mais que o salário (entrada extra), o anel fica cheio', () {
    expect(level(1500), 100);
  });

  test('sem salário informado não há nível', () {
    expect(iconLevelFor(remaining: 500, salary: 0), isNull);
    expect(iconLevelFor(remaining: 500, salary: -10), isNull);
  });
}
