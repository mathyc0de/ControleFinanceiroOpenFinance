import '../data/credentials.dart';

/// Credenciais em memória, no lugar do armazenamento seguro do aparelho (modo
/// demonstração e testes).
class MemoryCredentialsStore implements CredentialsStore {
  MemoryCredentialsStore([this._c]);

  Credentials? _c;

  @override
  Future<Credentials?> load() async => _c;

  @override
  Future<void> save(Credentials c) async => _c = c;

  @override
  Future<void> clear() async => _c = null;
}
