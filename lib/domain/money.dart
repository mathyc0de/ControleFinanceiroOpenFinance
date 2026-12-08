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

/// "R$ 1.234,56", com espaço não separável: o "R$" não fica sozinho no fim da linha.
String brl(double v) {
  final parts = v.abs().toStringAsFixed(2).split('.');
  final intPart = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  return '${v < 0 ? '-' : ''}R\$\u00a0$intPart,${parts[1]}';
}

final RegExp _thousandsOnly = RegExp(r'^\d{1,3}(\.\d{3})+$');

/// Lê um valor digitado em reais: "5000", "5.000", "5.000,50", "5000,5", "5000.50",
/// "R\$ 5.000,00". Vírgula é sempre o decimal; com ponto e sem vírgula, o ponto é
/// milhar só no formato "5.000"/"1.234.567". Devolve null se não for um número ≥ 0.
double? parseBrl(String text) {
  var s = text.replaceAll(RegExp(r'R\$|\s'), '');
  if (s.isEmpty) return null;
  if (s.contains(',')) {
    s = s.replaceAll('.', '').replaceAll(',', '.');
  } else if (_thousandsOnly.hasMatch(s)) {
    s = s.replaceAll('.', '');
  }
  if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(s)) return null;
  return round2(double.parse(s));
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
