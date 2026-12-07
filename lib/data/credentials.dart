/// Credenciais da Pluggy do próprio usuário, guardadas só no aparelho
/// (Keychain no iOS, Keystore/EncryptedSharedPreferences no Android).
library;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/domain.dart';

class Credentials {
  const Credentials({required this.clientId, required this.clientSecret, required this.itemIds});

  final String clientId;
  final String clientSecret;
  final List<String> itemIds;
}

class CredentialsError implements Exception {
  CredentialsError(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Valida o formulário. Secret em branco mantém o que já estava salvo.
Credentials validateCredentials({
  required String clientId,
  required String clientSecret,
  required String itemIdsText,
  String? savedSecret,
}) {
  final id = clientId.trim();
  final secret = clientSecret.trim().isNotEmpty ? clientSecret.trim() : (savedSecret ?? '');
  final itemIds = parseItemIds(itemIdsText);
  if (id.isEmpty) throw CredentialsError('Informe o Client ID.');
  if (secret.isEmpty) throw CredentialsError('Informe o Client Secret.');
  if (itemIds.isEmpty) throw CredentialsError('Informe pelo menos um Item ID.');
  final bad = invalidItemIds(itemIds);
  if (bad.isNotEmpty) {
    throw CredentialsError('Item ID inválido: ${bad.join(', ')} (formato: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx).');
  }
  return Credentials(clientId: id, clientSecret: secret, itemIds: itemIds);
}

abstract class CredentialsStore {
  Future<Credentials?> load();
  Future<void> save(Credentials c);
  Future<void> clear();
}

class SecureCredentialsStore implements CredentialsStore {
  SecureCredentialsStore([FlutterSecureStorage? storage]) : _s = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _s;
  static const _kId = 'pluggy_client_id';
  static const _kSecret = 'pluggy_client_secret';
  static const _kItems = 'pluggy_item_ids';

  @override
  Future<Credentials?> load() async {
    final id = await _s.read(key: _kId);
    final secret = await _s.read(key: _kSecret);
    final items = await _s.read(key: _kItems);
    if (id == null || secret == null || items == null) return null;
    return Credentials(clientId: id, clientSecret: secret, itemIds: parseItemIds(items));
  }

  @override
  Future<void> save(Credentials c) async {
    await _s.write(key: _kId, value: c.clientId);
    await _s.write(key: _kSecret, value: c.clientSecret);
    await _s.write(key: _kItems, value: c.itemIds.join(','));
  }

  @override
  Future<void> clear() async {
    for (final k in [_kId, _kSecret, _kItems]) {
      await _s.delete(key: k);
    }
  }
}

/// Para testes e para o modo sem armazenamento seguro.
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
