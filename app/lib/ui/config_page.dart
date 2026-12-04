import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/connection_check.dart';
import '../data/credentials.dart';
import '../data/pluggy_client.dart';
import '../providers.dart';
import 'guide.dart';

/// Configuração da Pluggy: credenciais, "Testar conexão" e guia.
class ConfigPage extends ConsumerStatefulWidget {
  const ConfigPage({super.key});

  @override
  ConsumerState<ConfigPage> createState() => _ConfigPageState();
}

class _ConfigPageState extends ConsumerState<ConfigPage> {
  final _clientId = TextEditingController();
  final _secret = TextEditingController();
  final _items = TextEditingController();
  bool _loaded = false;
  bool _busy = false;
  String? _error;
  List<ItemCheck>? _checks;

  @override
  void dispose() {
    _clientId.dispose();
    _secret.dispose();
    _items.dispose();
    super.dispose();
  }

  Credentials? get _saved => ref.read(credentialsProvider).value;

  Credentials _form() => validateCredentials(
    clientId: _clientId.text,
    clientSecret: _secret.text,
    itemIdsText: _items.text,
    savedSecret: _saved?.clientSecret,
  );

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on CredentialsError catch (e) {
      _error = e.message;
    } on PluggyException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _test() => _run(() async {
    final creds = _form();
    final client = ref.read(pluggyClientFactoryProvider)(creds);
    try {
      final checks = await checkConnection(client, creds.itemIds);
      if (mounted) setState(() => _checks = checks);
    } finally {
      client.close();
    }
  });

  Future<void> _save() => _run(() async {
    final creds = _form();
    final client = ref.read(pluggyClientFactoryProvider)(creds);
    try {
      await client.authenticate(); // valida antes de salvar
    } finally {
      client.close();
    }
    await ref.read(credentialsProvider.notifier).save(creds);
    _secret.clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Credenciais salvas neste aparelho.')));
    if (Navigator.of(context).canPop()) Navigator.of(context).pop();
  });

  void _fill(Credentials? c) {
    if (_loaded || c == null) return;
    _loaded = true;
    _clientId.text = c.clientId;
    _items.text = c.itemIds.join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(credentialsProvider);
    _fill(saved.value);
    final hasSecret = (saved.value?.clientSecret ?? '').isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('Configurar Pluggy')),
      body: saved.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Card(child: CredentialsGuide()),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('clientId'),
                  controller: _clientId,
                  decoration: const InputDecoration(labelText: 'Client ID', border: OutlineInputBorder()),
                  autocorrect: false,
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('clientSecret'),
                  controller: _secret,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: 'Client Secret',
                    helperText: hasSecret ? 'Já salvo. Deixe em branco para manter.' : null,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('itemIds'),
                  controller: _items,
                  minLines: 2,
                  maxLines: 6,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'Item IDs (um por banco, um por linha)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : _test,
                        icon: const Icon(Icons.wifi_tethering),
                        label: const Text('Testar conexão'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _save,
                        icon: const Icon(Icons.save),
                        label: const Text('Salvar'),
                      ),
                    ),
                  ],
                ),
                if (_busy) const Padding(padding: EdgeInsets.only(top: 16), child: LinearProgressIndicator()),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
                if (_checks != null) ...[const SizedBox(height: 16), for (final c in _checks!) _ItemCheckCard(c)],
                if (saved.value != null) ...[
                  const SizedBox(height: 24),
                  Text('Segurança', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  const Card(child: LockSwitch()),
                ],
              ],
            ),
    );
  }
}

class _ItemCheckCard extends StatelessWidget {
  const _ItemCheckCard(this.check);

  final ItemCheck check;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ok = check.ok && check.warnings.isEmpty;
    final updated = check.lastUpdatedAt.length >= 10 ? check.lastUpdatedAt.substring(0, 10) : '';
    return Card(
      child: ListTile(
        leading: Icon(
          ok ? Icons.check_circle : (check.ok ? Icons.warning_amber : Icons.error),
          color: ok ? Colors.green : (check.ok ? Colors.orange : scheme.error),
        ),
        title: Text(check.label),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (check.ok) Text('Status: ${check.status}${updated.isNotEmpty ? ' · atualizado em $updated' : ''}'),
            if (check.accounts.isNotEmpty) Text(check.accounts.join('\n')),
            for (final w in check.warnings) Text('⚠ $w', style: const TextStyle(color: Colors.orange)),
            if (check.error.isNotEmpty) Text(check.error, style: TextStyle(color: scheme.error)),
          ],
        ),
        isThreeLine: true,
      ),
    );
  }
}

/// Liga/desliga o bloqueio com biometria/PIN do aparelho.
class LockSwitch extends ConsumerStatefulWidget {
  const LockSwitch({super.key});

  @override
  ConsumerState<LockSwitch> createState() => _LockSwitchState();
}

class _LockSwitchState extends ConsumerState<LockSwitch> {
  bool _busy = false;
  String? _error;

  Future<void> _toggle(bool on) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await ref.read(lockEnabledProvider.notifier).set(on);
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final on = ref.watch(lockEnabledProvider).value ?? false;
    return SwitchListTile(
      key: const Key('lockSwitch'),
      secondary: const Icon(Icons.lock_outline),
      title: const Text('Bloquear o app'),
      subtitle: Text(
        _error ?? 'Pede a biometria ou o PIN do aparelho ao abrir e ao voltar para o app.',
        style: _error == null ? null : TextStyle(color: Theme.of(context).colorScheme.error),
      ),
      value: on,
      onChanged: _busy ? null : _toggle,
    );
  }
}
