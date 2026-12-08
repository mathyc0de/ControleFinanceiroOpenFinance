// Mescla do que veio da Pluggy com o que já estava guardado (dados sintéticos).
import 'package:controle_financeiro/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mescla atualiza, mantém o histórico e remove pendentes que sumiram', () {
    Tx r(String id, String acc, String status, String date, double amount) =>
        Tx(id: id, accountId: acc, accountType: 'BANK', status: status, dateIso: date, amount: amount);
    final existing = [
      r('a', 'x', 'POSTED', '2026-11-01', 1),
      r('old', 'x', 'POSTED', '2025-01-01', 2),
      r('gone', 'x', 'PENDING', '2026-12-01', 3),
      r('other', 'y', 'PENDING', '2026-12-02', 4),
    ];
    final merged = mergeTransactions(existing, [r('a', 'x', 'POSTED', '2026-11-01', 9)], {'x'});
    expect(merged.map((t) => t.id), ['other', 'a', 'old']);
    expect(merged.firstWhere((t) => t.id == 'a').amount, 9);
  });

  test('mescla: id repetido no que veio fica uma vez só, com a última ocorrência', () {
    Tx r(String id, double amount) =>
        Tx(id: id, accountId: 'x', accountType: 'BANK', dateIso: '2026-11-01', amount: amount);
    final merged = mergeTransactions([r('a', 1)], [r('a', 2), r('b', 5), r('a', 3)], {'x'});
    expect([for (final t in merged) '${t.id}:${t.amount}'], ['a:3.0', 'b:5.0']);
  });

  test('mescla faturas por id', () {
    const b1 = Bill(id: '1', accountId: 'c', dueDate: '2026-10-08', closingDate: '2026-10-01', totalAmount: 1);
    const b2 = Bill(id: '2', accountId: 'c', dueDate: '2026-11-08', closingDate: '2026-11-01', totalAmount: 2);
    const b1b = Bill(id: '1', accountId: 'c', dueDate: '2026-10-08', closingDate: '2026-10-01', totalAmount: 5);
    final m = mergeBills([b1, b2], [b1b]);
    expect(m.map((b) => [b.id, b.totalAmount]), [
      ['2', 2],
      ['1', 5],
    ]);
  });
}
