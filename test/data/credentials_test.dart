import 'package:controle_financeiro/data/credentials.dart';
import 'package:flutter_test/flutter_test.dart';

const itemA = 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee';

void main() {
  test('valida o formulário', () {
    final c = validateCredentials(clientId: ' id ', clientSecret: ' s ', itemIdsText: '$itemA\n$itemA');
    expect(
      [c.clientId, c.clientSecret, c.itemIds],
      [
        'id',
        's',
        [itemA],
      ],
    );
  });

  test('secret em branco mantém o salvo', () {
    final c = validateCredentials(clientId: 'id', clientSecret: '', itemIdsText: itemA, savedSecret: 'salvo');
    expect(c.clientSecret, 'salvo');
  });

  test('mensagens de erro', () {
    String err(String id, String s, String items) {
      try {
        validateCredentials(clientId: id, clientSecret: s, itemIdsText: items);
        return '';
      } on CredentialsError catch (e) {
        return e.message;
      }
    }

    expect(err('', 's', itemA), 'Informe o Client ID.');
    expect(err('id', '', itemA), 'Informe o Client Secret.');
    expect(err('id', 's', ' , '), 'Informe pelo menos um Item ID.');
    expect(err('id', 's', '$itemA, abc'), startsWith('Item ID inválido: abc'));
  });

  test('armazenamento em memória', () async {
    final store = MemoryCredentialsStore();
    expect(await store.load(), isNull);
    await store.save(const Credentials(clientId: 'id', clientSecret: 's', itemIds: [itemA]));
    expect((await store.load())!.itemIds, [itemA]);
    await store.clear();
    expect(await store.load(), isNull);
  });
}
