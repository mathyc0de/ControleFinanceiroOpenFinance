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
import 'money.dart';

/// As parcelas previstas que faltam nas compras parceladas de `txs` (sem incluí-las).
///
/// Cada compra é reconhecida pelas parcelas que já vieram: cartão + descrição (sem o
/// "n/N") + total de parcelas + fatura da 1ª parcela (a fatura da parcela n menos n − 1
/// meses), ou seja, a parcela n só é desta compra se estiver na fatura esperada. Não usa
/// a data da compra (há banco que a muda entre as parcelas) nem exige o mesmo valor (a
/// 1ª parcela pode vir com centavos ou juros a mais). Duas compras iguais na mesma
/// fatura são separadas pelo valor mais próximo. Só a parcela de maior número de cada
/// compra projeta as seguintes.
List<ClassifiedTx> projectedInstallments(List<ClassifiedTx> txs, List<Bill> bills, String today) {
  final groups = <String, List<ClassifiedTx>>{};
  for (final t in txs) {
    final n = t.tx.installmentNumber;
    final total = t.tx.totalInstallments;
    if (!t.isCard ||
        !t.isInstallment ||
        t.tx.isProjected ||
        n == null ||
        total == null ||
        n < 1 ||
        n > total ||
        t.billMonth.isEmpty ||
        t.amount <= 0) {
      continue;
    }
    final firstBill = monthAdd(t.billMonth, -(n - 1));
    (groups[[t.accountId, baseDescription(t.description).toLowerCase(), total, firstBill].join('|')] ??= []).add(t);
  }
  if (groups.isEmpty) return const [];

  final cycles = cardCycles(txs, bills);
  final out = <ClassifiedTx>[];
  for (final group in groups.values) {
    for (final purchase in _purchases(group)) {
      final s = purchase.last; // a parcela de maior número que já veio
      final last = s.tx.installmentNumber!;
      final total = s.tx.totalInstallments!;
      if (!s.isListed || last >= total) continue;
      final open = cycles[s.accountId]?.openBillMonth(today);
      if (open == null) continue;
      for (var n = last + 1; n <= total; n++) {
        final billMonth = monthAdd(s.billMonth, n - last);
        if (billMonth.compareTo(open) < 0) continue; // fatura fechada: vale o que veio
        out.add(_projected(s, n, n - last, billMonth));
      }
    }
  }
  return out;
}

/// Separa as parcelas de um grupo (mesmo cartão, descrição, total e fatura da 1ª
/// parcela) em compras: cada parcela continua a compra de número menor com o valor
/// mais próximo; se não houver, começa outra (duas compras iguais no mesmo ciclo).
List<List<ClassifiedTx>> _purchases(List<ClassifiedTx> parcels) {
  final purchases = <List<ClassifiedTx>>[];
  for (final p in stableSorted(parcels, (a, b) => a.tx.installmentNumber!.compareTo(b.tx.installmentNumber!))) {
    List<ClassifiedTx>? best;
    for (final c in purchases) {
      if (c.last.tx.installmentNumber! >= p.tx.installmentNumber!) continue;
      if (best == null || (c.last.amount - p.amount).abs() < (best.last.amount - p.amount).abs()) best = c;
    }
    if (best == null) {
      purchases.add([p]);
    } else {
      best.add(p);
    }
  }
  return purchases;
}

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
