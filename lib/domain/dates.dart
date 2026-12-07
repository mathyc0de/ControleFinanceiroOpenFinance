/// Datas como texto ('YYYY-MM-DD' e meses 'YYYY-MM'), no horário de Brasília.
library;

/// Brasil sem horário de verão desde 2019: UTC−3 fixo.
const Duration brtOffset = Duration(hours: 3);

const List<String> monthNames = [
  'jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez', //
];

String pad2(int n) => n.toString().padLeft(2, '0');

String _ymd(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${pad2(d.month)}-${pad2(d.day)}';

/// Lê um instante ISO. Sem fuso explícito, vale UTC (como `Date.parse` no JavaScript).
DateTime parseInstant(String iso) {
  final d = DateTime.parse(iso);
  if (d.isUtc) return d;
  return DateTime.utc(d.year, d.month, d.day, d.hour, d.minute, d.second, d.millisecond, d.microsecond);
}

/// Data local (YYYY-MM-DD, horário de Brasília) de um instante ISO/UTC.
String localDateOf(String iso) => _ymd(parseInstant(iso).subtract(brtOffset));

/// Hoje em Brasília.
String todayLocal([DateTime? now]) => _ymd((now ?? DateTime.now()).toUtc().subtract(brtOffset));

String monthOf(String date) => date.substring(0, 7);

final RegExp _isoDate = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// 'YYYY-MM-DD' de um dia que existe ('2026-02-30' e '' não são).
bool isIsoDate(String s) {
  if (!_isoDate.hasMatch(s)) return false;
  final d = DateTime.utc(_year(s), _month(s), int.parse(s.substring(8, 10)));
  return _ymd(d) == s;
}

int _year(String s) => int.parse(s.substring(0, 4));
int _month(String s) => int.parse(s.substring(5, 7));

String monthAdd(String month, int n) {
  var y = _year(month);
  var m = _month(month) - 1 + n;
  y += (m / 12).floor();
  m = ((m % 12) + 12) % 12;
  return '$y-${pad2(m + 1)}';
}

int daysInMonth(String month) => DateTime.utc(_year(month), _month(month) + 1, 0).day;

/// Número do dia desde a época (para diferenças em dias).
int dayNumber(String date) =>
    DateTime.utc(_year(date), _month(date), int.parse(date.substring(8, 10))).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;

/// "2026-12" -> "dez/2026"
String monthLabel(String month) => '${monthNames[_month(month) - 1]}/${month.substring(0, 4)}';

final RegExp _isoMonth = RegExp(r'^\d{4}-\d{2}$');
final RegExp _labelMonth = RegExp(r'^([a-zç]{3})/(\d{4})$');

/// "dez/2026" -> "2026-12" (aceita também "2026-12"); null se inválido.
String? parseMonthLabel(String? label) {
  final s = (label ?? '').trim().toLowerCase();
  if (_isoMonth.hasMatch(s)) return s;
  final m = _labelMonth.firstMatch(s);
  if (m == null) return null;
  final idx = monthNames.indexOf(m.group(1)!);
  return idx < 0 ? null : '${m.group(2)}-${pad2(idx + 1)}';
}
