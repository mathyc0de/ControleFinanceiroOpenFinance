/// Valores em reais e utilitários de soma/ordenação.
library;

/// Arredonda para centavos (meio centavo para longe do zero).
double round2(double x) => ((x + (x >= 0 ? 1 : -1) * 1e-9) * 100).roundToDouble() / 100;

double sumOf<T>(Iterable<T> list, double Function(T) fn) {
  var s = 0.0;
  for (final e in list) {
    s += fn(e);
  }
  return s;
}

/// "R$ 1.234,56"
String brl(double v) {
  final parts = v.abs().toStringAsFixed(2).split('.');
  final intPart = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  return '${v < 0 ? '-R\$ ' : 'R\$ '}$intPart,${parts[1]}';
}

/// Ordenação estável (o `List.sort` do Dart não garante estabilidade).
List<T> stableSorted<T>(Iterable<T> items, int Function(T a, T b) compare) {
  final indexed = items.toList().asMap().entries.toList()
    ..sort((a, b) {
      final c = compare(a.value, b.value);
      return c != 0 ? c : a.key.compareTo(b.key);
    });
  return [for (final e in indexed) e.value];
}
