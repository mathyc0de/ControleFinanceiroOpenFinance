/// Parcelas futuras que o banco ainda não mandou.
///
/// Alguns bancos mandam todas as parcelas de uma compra de uma vez (as futuras com a
/// fatura em que vão cair); outros só mandam cada parcela quando ela entra na fatura.
/// Para estes, a compra "1/10" sozinha deixaria as próximas faturas sem as parcelas 2 a
/// 10. Aqui elas entram previstas, com o valor da última parcela conhecida, uma por
/// fatura, só nas faturas ainda abertas; quando a real chega, a prevista some.
library;

import 'classify.dart';
import 'cycles.dart';
import 'dates.dart';
import 'models.dart';

/// As parcelas previstas que faltam nas compras parceladas de `txs` (sem incluí-las).
///
/// A parcela de uma compra é reconhecida por cartão + descrição (sem o "n/N") + total de
/// parcelas + número + valor (diferença menor que R$ 1, por causa dos centavos da
/// primeira). Não usa a data da compra: há banco que a muda entre as parcelas.
List<ClassifiedTx> projectedInstallments(List<ClassifiedTx> txs, List<Bill> bills, String today) {
  final parcels = [
    for (final t in txs)
      if (t.isCard &&
          t.isListed &&
          t.isInstallment &&
          t.amount > 0 &&
          t.billMonth.isNotEmpty &&
          !t.tx.isProjected &&
          t.tx.installmentNumber != null &&
          t.tx.totalInstallments != null &&
          t.tx.installmentNumber! < t.tx.totalInstallments!)
        t,
  ];
  if (parcels.isEmpty) return const [];
  final real = <String, List<double>>{};
  for (final t in txs) {
    final n = t.tx.installmentNumber;
    if (t.isCard && t.isInstallment && n != null && !t.tx.isProjected) (real[_parcelKey(t, n)] ??= []).add(t.amount);
  }
  bool arrived(ClassifiedTx s, int n) => (real[_parcelKey(s, n)] ?? const []).any((a) => (a - s.amount).abs() < 1);

  final cycles = cardCycles(txs, bills);
  final out = <ClassifiedTx>[];
  for (final s in parcels) {
    final last = s.tx.installmentNumber!;
    if (arrived(s, last + 1)) continue; // não é a última que veio desta compra
    final open = cycles[s.accountId]?.openBillMonth(today);
    if (open == null) continue;
    for (var n = last + 1; n <= s.tx.totalInstallments!; n++) {
      final billMonth = monthAdd(s.billMonth, n - last);
      if (billMonth.compareTo(open) < 0 || arrived(s, n)) continue; // fatura fechada: vale o que veio
      out.add(_projected(s, n, n - last, billMonth));
    }
  }
  return out;
}

String _parcelKey(ClassifiedTx t, int n) =>
    [t.accountId, baseDescription(t.description).toLowerCase(), t.tx.totalInstallments, n].join('|');

ClassifiedTx _projected(ClassifiedTx s, int n, int shift, String billMonth) {
  final t = s.tx;
  final base = baseDescription(t.description);
  final dateIso = _shiftMonths(t.dateIso, shift);
  return ClassifiedTx(
    Tx(
      id: 'prevista:${t.id}:$n',
      accountId: t.accountId,
      accountType: t.accountType,
      dateIso: dateIso,
      amount: t.amount,
      description: base == t.description.trim() ? t.description : '$base $n/${t.totalInstallments}',
      status: txStatusProjected,
      pluggyCategory: t.pluggyCategory,
      paymentType: t.paymentType,
      billMonth: billMonth,
      installmentNumber: n,
      totalInstallments: t.totalInstallments,
      purchaseDate: t.purchaseDate,
      counterparty: t.counterparty,
    ),
    kind: s.kind, // "Não contar" vale para a compra inteira (mesma chave)
    spend: s.spend,
    category: s.category,
    localDate: localDateOf(dateIso),
    counterparty: s.counterparty,
  );
}

/// '2026-11-18T11:57:25.000Z' + 2 meses → '2027-01-18T11:57:25.000Z' (dia limitado ao mês).
String _shiftMonths(String iso, int n) {
  final month = monthAdd(iso.substring(0, 7), n);
  final day = int.parse(iso.substring(8, 10)).clamp(1, daysInMonth(month));
  return '$month-${pad2(day)}${iso.substring(10)}';
}
