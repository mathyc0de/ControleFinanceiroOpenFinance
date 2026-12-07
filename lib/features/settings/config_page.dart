import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/report.dart';
import '../../data/connection_check.dart';
import '../../data/credentials.dart';
import '../../data/pluggy_client.dart';
import '../../domain/domain.dart';
import '../../ui/design.dart';
import '../../ui/format.dart';
import 'config_controller.dart';
import 'credentials_guide.dart';
import 'credentials_providers.dart';
import 'lock_switch.dart';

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
    } on InvalidCredentialsException catch (e) {
      _error = e.message;
    } on PluggyException catch (e) {
      _error = e.message;
    } on Object catch (e, st) {
      // ex.: o armazenamento seguro do aparelho recusou gravar
      reportError('configuração', e, st);
      _error = 'Não foi possível concluir. Tente de novo.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _test() => _run(() async {
    final checks = await ref.read(configControllerProvider).testConnection(_form());
    if (mounted) setState(() => _checks = checks);
  });

  Future<void> _save() => _run(() async {
    await ref.read(configControllerProvider).saveValidated(_form());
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
          ? const Center(child: Spinner())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              children: [
                const Section(children: [CredentialsGuide()]),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('clientId'),
                  controller: _clientId,
                  decoration: const InputDecoration(labelText: 'Client ID'),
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
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('itemIds'),
                  controller: _items,
                  minLines: 2,
                  maxLines: 6,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: 'Item IDs (um por banco, um por linha)'),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : _test,
                        icon: const Icon(Icons.wifi_tethering_rounded),
                        label: const Text('Testar conexão'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _save,
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Salvar'),
                      ),
                    ),
                  ],
                ),
                if (_busy) const Padding(padding: EdgeInsets.only(top: 16), child: Spinner()),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 16, 4, 0),
                    child: Text(_error!, style: AppText.subheadline.copyWith(color: context.colors.negative)),
                  ),
                if (_checks != null)
                  Section(
                    header: 'Conexão',
                    children: [for (final c in _checks!) _ItemCheckRow(c, ref.read(clockProvider)())],
                  ),
                if (saved.value != null) const Section(header: 'Segurança', children: [LockSwitch()]),
              ],
            ),
    );
  }
}

class _ItemCheckRow extends StatelessWidget {
  const _ItemCheckRow(this.check, this.now);

  final ItemCheck check;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ok = check.ok && check.warnings.isEmpty;
    final updatedAt = DateTime.tryParse(check.lastUpdatedAt);
    return ListTile(
      leading: ok
          ? const IconTile(Icons.check_circle_rounded, tone: Tone.positive)
          : check.ok
          ? const IconTile(Icons.warning_rounded, tone: Tone.warning)
          : const IconTile(Icons.error_rounded, tone: Tone.negative),
      title: Text(check.label),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (check.ok)
            Text(
              '${itemStatusLabel(check.status)}'
              '${updatedAt != null ? ' · dados do Meu Pluggy de ${relativeDateTime(updatedAt, now)}' : ''}',
            ),
          if (check.accounts.isNotEmpty) Text(check.accounts.join('\n')),
          for (final w in check.warnings) Text(w, style: TextStyle(color: c.warning)),
          if (check.error.isNotEmpty) Text(check.error, style: TextStyle(color: c.negative)),
        ],
      ),
    );
  }
}
