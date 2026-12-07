// Avisos do sync (dados sintéticos).
import 'package:controle_financeiro/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('avisos de item: status, consentimento, sem contas e dados parados', () {
    final now = DateTime.parse('2026-11-20T15:00:00Z');
    const ok = PluggyItem(
      status: 'UPDATED',
      executionStatus: 'SUCCESS',
      lastUpdatedAt: '2026-11-20T10:00:00Z',
      consentExpiresAt: '2027-11-20T00:00:00Z',
    );
    expect(itemWarnings(ok, 2, now), isEmpty);
    expect(
      itemWarnings(ok.copyWith(status: 'OUTDATED', executionStatus: 'ERROR'), 2, now).first,
      allOf(contains('falhou;'), isNot(contains('ERROR'))),
    );
    expect(
      itemWarnings(ok.copyWith(status: 'LOGIN_ERROR', errorMessage: 'Consentimento revogado'), 2, now).first,
      contains('erro de acesso ao banco no Meu Pluggy (Consentimento revogado)'),
    );
    expect(
      itemWarnings(ok.copyWith(consentExpiresAt: '2026-11-01T00:00:00Z'), 2, now).first,
      contains('consentimento venceu em 01/11/2026'),
    );
    expect(itemWarnings(ok, 0, now).first, contains('nenhuma conta'));
    expect(
      itemWarnings(ok.copyWith(lastUpdatedAt: '2026-11-10T00:00:00Z'), 2, now).first,
      contains('desde 10/11/2026'),
    );
    expect(itemWarnings(ok.copyWith(status: 'UPDATING'), 2, now), isEmpty); // atualizando agora: não é erro
  });

  test('cartão com limite usado e nenhuma transação vira aviso', () {
    expect(
      accountWarnings(const Account(type: 'CREDIT', balance: 300), 0).first,
      contains('não enviou nenhuma compra'),
    );
    expect(accountWarnings(const Account(type: 'CREDIT', balance: 300), 5), isEmpty);
    expect(accountWarnings(const Account(type: 'CREDIT', balance: 0), 0), isEmpty);
    expect(accountWarnings(const Account(type: 'BANK', balance: 300), 0), isEmpty);
  });
}
