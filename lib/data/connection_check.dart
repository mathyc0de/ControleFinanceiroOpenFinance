/// "Testar conexão": autentica e confere cada banco (item) configurado.
library;

import '../domain/domain.dart';
import 'pluggy_client.dart';

class ItemCheck {
  const ItemCheck({
    required this.itemId,
    required this.ok,
    this.label = '',
    this.status = '',
    this.lastUpdatedAt = '',
    this.accounts = const [],
    this.warnings = const [],
    this.error = '',
  });

  final String itemId;

  /// A Pluggy respondeu para este item (pode ter avisos mesmo assim).
  final bool ok;
  final String label;
  final String status;
  final String lastUpdatedAt;
  final List<String> accounts;
  final List<String> warnings;
  final String error;
}

/// Lança [PluggyException] se a credencial for recusada; erros de um item não derrubam os outros.
Future<List<ItemCheck>> checkConnection(PluggyClient client, List<String> itemIds, {DateTime? now}) async {
  await client.authenticate();
  final at = now ?? DateTime.now().toUtc();
  final out = <ItemCheck>[];
  for (final id in itemIds) {
    try {
      final item = await client.item(id);
      final accs = await client.accounts(id);
      out.add(
        ItemCheck(
          itemId: id,
          ok: true,
          label: bankLabel(id, item, accs),
          status: item.status,
          lastUpdatedAt: item.lastUpdatedAt,
          accounts: [for (final a in accs) accountLabel(a.type, a.name)],
          warnings: itemWarnings(item, accs.length, at),
        ),
      );
    } on PluggyException catch (e) {
      out.add(ItemCheck(itemId: id, ok: false, label: bankLabel(id, null, const []), error: e.message));
    }
  }
  return out;
}
