import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/domain.dart';
import '../providers.dart';
import 'bills_tab.dart';
import 'config_page.dart';
import 'month_tab.dart';
import 'recurring_page.dart';
import 'summary_tab.dart';
import 'sync_log_page.dart';

/// Tela principal: abas "Mês atual" e "Faturas". Sincroniza ao abrir; em cada aba,
/// puxar para baixo sincroniza de novo.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(syncControllerProvider.notifier).sync());
  }

  void _open(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final syncing = ref.watch(syncControllerProvider);
    final month = monthLabel(monthOf(todayLocal(ref.watch(clockProvider)())));
    return Scaffold(
      appBar: AppBar(
        title: Text(['Mês atual · $month', 'Faturas', 'Resumo'][_tab]),
        actions: [
          IconButton(
            tooltip: 'Recorrentes',
            icon: const Icon(Icons.repeat),
            onPressed: () => _open(const RecurringsPage()),
          ),
          IconButton(
            tooltip: 'Log de sincronização',
            icon: const Icon(Icons.history),
            onPressed: () => _open(const SyncLogPage()),
          ),
          IconButton(
            tooltip: 'Configurar Pluggy',
            icon: const Icon(Icons.settings),
            onPressed: () => _open(const ConfigPage()),
          ),
        ],
        bottom: syncing
            ? const PreferredSize(preferredSize: Size.fromHeight(4), child: LinearProgressIndicator())
            : null,
      ),
      body: IndexedStack(index: _tab, children: const [MonthTab(), BillsTab(), SummaryTab()]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.calendar_month), label: 'Mês atual'),
          NavigationDestination(icon: Icon(Icons.credit_card), label: 'Faturas'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Resumo'),
        ],
      ),
    );
  }
}
