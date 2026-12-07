import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/domain.dart';
import '../../ui/design.dart';
import '../recurring/recurrings_page.dart';
import '../sync/sync_log_page.dart';
import '../transactions/ledger_providers.dart';
import 'config_page.dart';
import 'lock_switch.dart';

/// Ajustes: credenciais da Pluggy, recorrentes, bloqueio e histórico do sync, num
/// lugar só (o topo da tela inicial tem só este botão).
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  static const title = 'Ajustes';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recurrings = ref.watch(localDataProvider).value?.recurrings.length;
    void open(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    Widget link(String key, IconData icon, String title, String subtitle, Widget page, {Tone tone = Tone.accent}) =>
        ListTile(
          key: Key(key),
          leading: IconTile(icon, tone: tone),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: const Chevron(),
          onTap: () => open(page),
        );
    return Scaffold(
      appBar: AppBar(title: const Text(title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpace.lg, 0, AppSpace.lg, AppSpace.xxxl),
        children: [
          Section(
            header: 'Planejamento',
            children: [
              link('settingsRecurrings', Icons.event_repeat_rounded, 'Recorrentes', switch (recurrings) {
                null || 0 => 'Assinaturas e contas fixas, previstas até a cobrança chegar',
                final n => '${plural(n, 'cadastrada', 'cadastradas')}; previstas até a cobrança chegar',
              }, const RecurringsPage()),
            ],
          ),
          Section(
            header: 'Conexão',
            footer: 'As credenciais e os dados ficam só neste aparelho; o app fala apenas com a Pluggy.',
            children: [
              link(
                'settingsCredentials',
                Icons.key_rounded,
                'Credenciais da Pluggy',
                'Client ID, Client Secret e os bancos conectados',
                const ConfigPage(),
                tone: Tone.blue,
              ),
              link(
                'settingsSyncLog',
                Icons.history_rounded,
                'Histórico de sincronização',
                'Quando sincronizou, avisos e detalhes de erros',
                const SyncLogPage(),
                tone: Tone.gray,
              ),
            ],
          ),
          const Section(header: 'Segurança', children: [LockSwitch()]),
        ],
      ),
    );
  }
}
