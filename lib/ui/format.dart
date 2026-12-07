/// Textos curtos das telas: datas, valores e estados.
library;

import '../domain/domain.dart';

/// "13/12" a partir de 'YYYY-MM-DD' (vazio se não houver data).
String shortDate(String d) => d.length >= 10 ? '${d.substring(8, 10)}/${d.substring(5, 7)}' : '';

/// "Dezembro": a primeira letra em maiúscula.
String capitalized(String s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

/// "dezembro" a partir de 'YYYY-MM'.
String monthName(String month) => longMonthLabel(month).split(' de ').first;

/// "dezembro de 2026" a partir de 'YYYY-MM'.
String longMonthLabel(String month) {
  const names = [
    'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', //
    'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
  ];
  return '${names[int.parse(month.substring(5, 7)) - 1]} de ${month.substring(0, 4)}';
}

/// "04/12/2026 18:30" no horário do aparelho.
String shortDateTime(DateTime d) {
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(l.day)}/${two(l.month)}/${l.year} ${two(l.hour)}:${two(l.minute)}';
}

/// "hoje às 18:30", "ontem às 18:30", "em 04/12 às 18:30" ou "em 04/12/2025 às 18:30",
/// no horário do aparelho.
String relativeDateTime(DateTime d, DateTime now) {
  final l = d.toLocal();
  final n = now.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  final time = 'às ${two(l.hour)}:${two(l.minute)}';
  final day = DateTime(l.year, l.month, l.day);
  final days = DateTime(n.year, n.month, n.day).difference(day).inHours ~/ 24;
  if (days == 0) return 'hoje $time';
  if (days == 1) return 'ontem $time';
  return 'em ${two(l.day)}/${two(l.month)}${l.year == n.year ? '' : '/${l.year}'} $time';
}

/// "1.234,56": o valor em reais sem o "R$ ", para um campo com o prefixo fixo.
String plainAmount(double v) => brl(v).replaceFirst('R\$\u00a0', '');

/// "1,2 mil", "15 mil", "800" (eixo do gráfico, em reais).
String compactBrl(double v) {
  final a = v.abs();
  if (a < 1000) return '${v.round()}';
  final k = v / 1000;
  return '${(a >= 10000 ? k.toStringAsFixed(0) : k.toStringAsFixed(1)).replaceAll('.', ',')} mil';
}

/// "fechada em 01/12" / "aberta, fecha em 28/12" (vazio sem ciclo conhecido).
String billStatus(BillView b) => b.closed
    ? 'fechada em ${shortDate(b.closeDate)}'
    : b.closeDate.isNotEmpty
    ? 'aberta, fecha em ${shortDate(b.closeDate)}'
    : '';

/// "parcela 2/10" (null se não for parcelada).
String? installmentLabel(ClassifiedTx t) {
  final n = t.tx.installmentNumber;
  return n != null && t.isInstallment ? 'parcela $n/${t.tx.totalInstallments ?? '?'}' : null;
}
