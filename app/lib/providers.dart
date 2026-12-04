/// Injeção de dependências (Riverpod). Os testes sobrescrevem estes providers.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/credentials.dart';
import 'data/pluggy_client.dart';

final credentialsStoreProvider = Provider<CredentialsStore>((ref) => SecureCredentialsStore());

/// Cria um cliente da Pluggy para as credenciais dadas.
final pluggyClientFactoryProvider = Provider<PluggyClient Function(Credentials)>(
  (ref) =>
      (c) => PluggyClient(clientId: c.clientId, clientSecret: c.clientSecret),
);

/// Credenciais salvas no aparelho (null: ainda não configurado).
final credentialsProvider = AsyncNotifierProvider<CredentialsNotifier, Credentials?>(CredentialsNotifier.new);

class CredentialsNotifier extends AsyncNotifier<Credentials?> {
  @override
  Future<Credentials?> build() => ref.read(credentialsStoreProvider).load();

  Future<void> save(Credentials c) async {
    await ref.read(credentialsStoreProvider).save(c);
    state = AsyncData(c);
  }

  Future<void> clear() async {
    await ref.read(credentialsStoreProvider).clear();
    state = const AsyncData(null);
  }
}
