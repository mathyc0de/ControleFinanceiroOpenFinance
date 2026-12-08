/// Credenciais da Pluggy salvas no aparelho.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/credentials.dart';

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
