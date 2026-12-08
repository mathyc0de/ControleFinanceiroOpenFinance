// Nomes curtos de bancos e contas (dados sintéticos).
import 'package:controle_financeiro/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nome do banco para avisos', () {
    const id = '12345678-aaaa-bbbb-cccc-dddddddddddd';
    const meu = PluggyItem(connectorName: 'MeuPluggy');
    expect(bankLabel(id, meu, [const Account(name: 'Banco Exemplo S.A. - IP')]), 'Banco Exemplo S.A.');
    expect(
      bankLabel(id, null, [
        const Account(type: 'CREDIT', name: 'Platinum'),
        const Account(type: 'BANK', name: 'Banco Z - IP'),
      ]),
      'Banco Z',
    );
    expect(bankLabel(id, meu, []), 'Banco 12345678…');
    expect(bankLabel(id, const PluggyItem(connectorName: 'Banco Y'), []), 'Banco Y');
  });

  test('rótulo da conta: tipo e nome curto', () {
    expect(shortName('Banco Exemplo S.A. - IP'), 'Banco Exemplo S.A.');
    expect(accountLabel('BANK', 'Banco Exemplo - IP'), 'Conta · Banco Exemplo');
    expect(accountLabel('CREDIT', 'Cartão Exemplo Gold Internacional Plus'), 'Cartão Exemplo Gold Int…');
    expect(accountLabel('CREDIT', ''), 'Cartão');
    expect(accountLabel('CREDIT', 'Platinum'), 'Cartão · Platinum');
  });
}
