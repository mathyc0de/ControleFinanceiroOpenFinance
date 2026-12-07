import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../ui/design.dart';
import '../bills/bills_tab.dart';
import '../month/month_tab.dart';
import '../recurring/recurrings_page.dart';
import '../settings/config_page.dart';
import '../summary/summary_tab.dart';
import '../sync/sync_providers.dart';

/// Tela principal: abas "Mês atual", "Faturas" e "Resumo" sob uma barra de abas
/// flutuante. Sincroniza ao abrir; em cada aba, puxar para baixo sincroniza de novo.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  static const titles = ['Mês atual', 'Faturas', 'Resumo'];

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> with WidgetsBindingObserver {
  int _tab = 0;

  /// Se cada aba já rolou para baixo do título grande (aí a barra de cima mostra o
  /// título pequeno, sobre vidro).
  final _scrolled = [false, false, false];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // o sync não lança: falhas vão para o log e aparecem no topo das abas
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(ref.read(syncControllerProvider.notifier).sync()));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// De volta ao primeiro plano (talvez dias depois): relê a data de hoje.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) ref.invalidate(todayProvider);
  }

  void _open(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  Widget _track(int i, Widget tab) => NotificationListener<Notification>(
    onNotification: (n) {
      // rolagem do usuário ou mudança do conteúdo (a lista recarrega e volta ao topo)
      final (depth, metrics) = switch (n) {
        ScrollNotification() => (n.depth, n.metrics),
        ScrollMetricsNotification() => (n.depth, n.metrics),
        _ => (-1, null),
      };
      if (depth != 0 || metrics == null || metrics.axis != Axis.vertical) return false;
      final scrolled = metrics.pixels > 40;
      if (scrolled != _scrolled[i]) setState(() => _scrolled[i] = scrolled);
      return false;
    },
    child: tab,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final syncing = ref.watch(syncControllerProvider);
    final scrolled = _scrolled[_tab];
    Widget action(String tooltip, IconData icon, Widget page) => Padding(
      padding: const EdgeInsets.only(left: 8),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, size: 20),
        style: IconButton.styleFrom(backgroundColor: c.fillSecondary, fixedSize: const Size(36, 36)),
        constraints: const BoxConstraints.tightFor(width: 44, height: 44),
        onPressed: () => _open(page),
      ),
    );
    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: Stack(
          children: [
            // vidro só depois que o título grande sai da tela
            Positioned.fill(
              child: AnimatedOpacity(
                opacity: scrolled ? 1 : 0,
                duration: const Duration(milliseconds: 150),
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.materialBar,
                        border: Border(bottom: BorderSide(color: c.separator, width: 0.5)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            AppBar(
              backgroundColor: const Color(0x00000000),
              leading: syncing ? const Center(child: Spinner(radius: 9)) : null,
              title: AnimatedOpacity(
                opacity: scrolled ? 1 : 0,
                duration: const Duration(milliseconds: 150),
                child: Text(HomePage.titles[_tab]),
              ),
              actions: [
                action('Recorrentes', Icons.event_repeat_rounded, const RecurringsPage()),
                action('Configurar Pluggy', Icons.settings_rounded, const ConfigPage()),
                const SizedBox(width: 8),
              ],
            ),
          ],
        ),
      ),
      body: IndexedStack(
        index: _tab,
        children: [_track(0, const MonthTab()), _track(1, const BillsTab()), _track(2, const SummaryTab())],
      ),
      bottomNavigationBar: GlassTabBar(
        selected: _tab,
        onChanged: (i) => setState(() => _tab = i),
        items: [
          (Icons.calendar_month, HomePage.titles[0]),
          (Icons.credit_card, HomePage.titles[1]),
          (Icons.bar_chart, HomePage.titles[2]),
        ],
      ),
    );
  }
}
