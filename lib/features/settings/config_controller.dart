/// Ações da tela de configuração que falam com a Pluggy: testar e salvar as credenciais.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/connection_check.dart';
import '../../data/credentials.dart';
import 'credentials_providers.dart';

final configControllerProvider = Provider<ConfigController>(ConfigController.new);

class ConfigController {
  ConfigController(this._ref);

  final Ref _ref;

  /// "Testar conexão": autentica e confere cada banco. Lança `PluggyException` se a
  /// credencial for recusada.
  Future<List<ItemCheck>> testConnection(Credentials creds) async {
    final client = _ref.read(pluggyClientFactoryProvider)(creds);
    try {
      return await checkConnection(client, creds.itemIds, now: _ref.read(clockProvider)().toUtc());
    } finally {
      client.close();
    }
  }

  /// Autentica antes de salvar: uma credencial recusada (`PluggyException`) não é salva.
  Future<void> saveValidated(Credentials creds) async {
    final client = _ref.read(pluggyClientFactoryProvider)(creds);
    try {
      await client.authenticate();
    } finally {
      client.close();
    }
    await _ref.read(credentialsProvider.notifier).save(creds);
  }
}
