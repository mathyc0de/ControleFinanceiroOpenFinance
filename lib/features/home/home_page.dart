import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../ui/design.dart';
import '../bills/bills_tab.dart';
import '../month/month_providers.dart';
import '../month/month_tab.dart';
import '../settings/settings_page.dart';
import '../summary/summary_tab.dart';
import '../sync/sync_providers.dart';
import 'app_icon_sync.dart';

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

  /// Ícone do app no nível do que resta no mês.
  late final _icon = AppIconSync(ref.read(appIconProvider));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.listenManual(currentMonthProvider, (_, next) => _icon.update(next.value), fireImmediately: true);
    // o sync não lança: falhas vão para o log e aparecem no topo das abas
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(ref.read(syncControllerProvider.notifier).sync()));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// De volta ao primeiro plano (talvez dias depois): relê a data de hoje. Indo para o
  /// segundo plano: é quando o Android aceita trocar o ícone.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) ref.invalidate(todayProvider);
    if (state == AppLifecycleState.paused) _icon.onBackground();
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
              // com o título grande à vista, a linha do sync já diz "Sincronizando…"
              leading: syncing && scrolled
                  ? Semantics(
                      label: 'Sincronizando',
                      child: const Center(child: Spinner()),
                    )
                  : null,
              title: scrolled || !ref.watch(demoModeProvider)
                  ? AnimatedOpacity(
                      opacity: scrolled ? 1 : 0,
                      duration: const Duration(milliseconds: 150),
                      child: Text(HomePage.titles[_tab]),
                    )
                  : const Pill('Demonstração', key: Key('demoBadge')),
              actions: [
                AppBarAction(
                  tooltip: SettingsPage.title,
                  icon: Icons.settings_rounded,
                  onPressed: () => _open(const SettingsPage()),
                ),
                const SizedBox(width: AppSpace.xs),
              ],
            ),
          ],
        ),
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          _track(0, MonthTab(onOpenBills: () => setState(() => _tab = 1))),
          _track(1, const BillsTab()),
          _track(2, const SummaryTab()),
        ],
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
