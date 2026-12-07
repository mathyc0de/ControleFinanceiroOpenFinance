/// Cobranças recorrentes (#16), no cartão e na conta corrente.
///
/// - Cartão: a recorrente entra prevista em cada fatura ainda aberta daquele cartão.
/// - Conta: entra como saída prevista no mês (o atual e os futuros).
/// - Quando a cobrança real chega (mesma conta, descrição ou favorecido contendo o
///   texto de reconhecimento, sem diferenciar maiúsculas nem acentos, e mesmo ciclo),
///   a prevista some e vale o valor real.
/// - Se o ciclo fecha sem a real, a prevista some dele e continua no seguinte.
/// - Transações que casam com uma recorrente ficam fora das médias das estimativas.
library;

import 'classify.dart';
import 'cycles.dart';
import 'models.dart';

class Recurring {
  const Recurring({
    required this.id,
    required this.name,
    required this.amount,
    required this.accountId,
    required this.accountType,
    required this.matchText,
  });

  final int id;
  final String name;

  /// Valor previsto (positivo: saída).
  final double amount;
  final String accountId;

  /// CREDIT ou BANK (vazio: conta que não existe mais; a recorrente fica parada).
  final String accountType;

  /// Texto que reconhece a cobrança real.
  final String matchText;

  bool get isCard => accountType == accountTypeCredit;
  bool get isBank => accountType == accountTypeBank;
}

const Map<String, String> _accents = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', //
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', //
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', //
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u', //
  'ç': 'c', 'ñ': 'n',
};

/// Minúsculas, sem acentos e com espaços simples: "  Música  Plus" → "musica plus".
String foldText(String s) =>
    s.toLowerCase().split('').map((c) => _accents[c] ?? c).join().replaceAll(RegExp(r'\s+'), ' ').trim();

/// Texto de reconhecimento sugerido para uma transação: o favorecido (ou a descrição)
/// sem o sufixo de parcela.
String defaultMatchText(ClassifiedTx t) => baseDescription(t.counterparty);

/// A transação é a cobrança real desta recorrente (sem olhar o ciclo)? Só uma saída
/// conta: um estorno (crédito) com o mesmo texto não é a cobrança.
bool matchesRecurring(ClassifiedTx t, Recurring r) => _matches(t, r.accountId, r.matchText);

bool _matches(ClassifiedTx t, String accountId, String matchText) {
  if (t.accountId != accountId || !t.isListed || t.tx.isProjected || t.value <= 0) return false;
  final key = foldText(matchText);
  if (key.isEmpty) return false;
  return foldText(t.description).contains(key) || foldText(t.counterparty).contains(key);
}

/// As transações que uma recorrente da conta `accountId` com este texto reconheceria
/// (prévia do formulário, antes de salvar).
List<ClassifiedTx> recurringMatches(Iterable<ClassifiedTx> txs, String accountId, String matchText) => [
  for (final t in txs)
    if (_matches(t, accountId, matchText)) t,
];

/// Letras mínimas do texto de reconhecimento (sem contar espaços extras): menos que isso
/// casaria com quase tudo.
const int matchTextMinLength = 3;

/// O texto de reconhecimento tem letras suficientes?
bool isUsableMatchText(String matchText) => foldText(matchText).length >= matchTextMinLength;

/// Valida o formulário da recorrente: a mensagem do primeiro problema, ou null se
/// estiver tudo certo.
String? validateRecurring({
  required String name,
  required double? amount,
  required String? accountId,
  required String matchText,
}) {
  if (name.trim().isEmpty) return 'Informe o nome.';
  if (amount == null || amount <= 0) return 'Informe o valor, ex.: 39,90';
  if (accountId == null) return 'Escolha o cartão ou a conta.';
  if (!isUsableMatchText(matchText)) {
    return 'O texto de reconhecimento precisa de pelo menos $matchTextMinLength letras.';
  }
  return null;
}

bool matchesAnyRecurring(ClassifiedTx t, Iterable<Recurring> rs) => rs.any((r) => matchesRecurring(t, r));

/// Recorrentes de cartão ainda sem a cobrança real na fatura `billMonth`, só nos
/// cartões em que essa fatura ainda está aberta.
List<Recurring> pendingCardRecurrings(
  List<ClassifiedTx> txs,
  List<Recurring> recurrings,
  Map<String, CardCycle> cycles,
  String billMonth,
  String today,
) => [
  for (final r in recurrings)
    if (r.isCard &&
        cycles.containsKey(r.accountId) &&
        billMonth.compareTo(cycles[r.accountId]!.openBillMonth(today)) >= 0 &&
        !txs.any((t) => t.isCard && t.billMonth == billMonth && matchesRecurring(t, r)))
      r,
];

/// Recorrentes da conta corrente ainda sem a cobrança real em `month` (o mês atual ou
/// um futuro; num mês que já acabou, nada fica previsto). Só cumpre a recorrente a
/// cobrança que já saiu (data até hoje): um débito agendado para depois de hoje não
/// entra nos "Gastos na conta já feitos", então a prevista continua valendo por ele.
List<Recurring> pendingBankRecurrings(List<ClassifiedTx> txs, List<Recurring> recurrings, String month, String today) {
  if (month.compareTo(today.substring(0, 7)) < 0) return const [];
  return [
    for (final r in recurrings)
      if (r.isBank &&
          !txs.any((t) => !t.isCard && t.month == month && t.localDate.compareTo(today) <= 0 && matchesRecurring(t, r)))
        r,
  ];
}
