/// Junção do que veio da Pluggy com o que já está no aparelho.
library;

import 'models.dart';
import 'money.dart';

/// - o que veio agora substitui a versão guardada (valor e status podem mudar);
/// - um id repetido no que veio (páginas do cursor que se sobrepõem) fica uma vez só,
///   com a última ocorrência;
/// - mantém o histórico antigo que a Pluggy não devolve mais;
/// - remove pendentes que sumiram da origem (canceladas/substituídas), mas só das
///   contas que sincronizaram agora (se um banco falhou, nada dele é apagado).
///
/// As marcações do usuário ficam em outra tabela, chaveadas por `itemKey`/id, e por
/// isso não passam por aqui.
List<Tx> mergeTransactions(List<Tx> existing, List<Tx> fetched, Set<String> syncedAccountIds) {
  final byId = <String, Tx>{for (final r in fetched) r.id: r};
  final seen = byId.keys.toSet();
  final out = [
    ...byId.values,
    for (final r in existing)
      if (!seen.contains(r.id) && !(syncedAccountIds.contains(r.accountId) && r.isPending)) r,
  ];
  return stableSorted(out, (a, b) => b.dateIso.compareTo(a.dateIso));
}

/// Mescla faturas por id (a Pluggy só devolve as ~12 últimas). Faturas sem data de
/// vencimento ou de fechamento válida ficam de fora (inclusive as já guardadas).
List<Bill> mergeBills(List<Bill> existing, List<Bill> fetched) {
  final byId = <String, Bill>{
    for (final b in existing)
      if (b.isValid) b.id: b,
    for (final b in fetched)
      if (b.isValid) b.id: b,
  };
  return stableSorted(byId.values, (a, b) => b.dueDate.compareTo(a.dueDate));
}
