import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/connection_check.dart';
import '../data/sync.dart';
import '../domain/domain.dart';
import '../providers.dart';
import 'config_page.dart';
import 'sync_log_page.dart';

/// Tela "Mês atual": salário, gastos do mês, "Resta no mês", o detalhamento e os
/// itens já lançados. Sincroniza ao abrir e com puxar para atualizar.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  Future<void> _sync() => ref.read(syncControllerProvider.notifier).sync();

  void _open(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final syncing = ref.watch(syncControllerProvider);
    final month = ref.watch(currentMonthProvider);
    final today = todayLocal(ref.watch(clockProvider)());
    return Scaffold(
      appBar: AppBar(
        title: Text('Mês atual · ${monthLabel(monthOf(today))}'),
        actions: [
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
      body: RefreshIndicator(
        onRefresh: _sync,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _SyncStatus(syncing: syncing, onTap: () => _open(const SyncLogPage())),
            ...switch (month) {
              AsyncData(value: final fc?) => _month(context, fc),
              AsyncData() => [
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.inbox),
                    title: Text('Sem transações ainda.'),
                    subtitle: Text('Puxe a tela para baixo para sincronizar com a Pluggy.'),
                  ),
                ),
              ],
              AsyncError(:final error) => [Text('Erro ao ler os dados: $error')],
              _ => [
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
            },
          ],
        ),
      ),
    );
  }

  List<Widget> _month(BuildContext context, MonthForecast fc) {
    final accounts = ref.watch(localDataProvider).value?.accounts ?? const {};
    final hasSalary = (ref.watch(salaryProvider).value ?? 0) > 0;
    final text = Theme.of(context).textTheme;
    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Resta no mês', style: text.titleMedium),
              const SizedBox(height: 4),
              if (hasSalary)
                Text(
                  brl(fc.remaining),
                  key: const Key('remaining'),
                  style: text.headlineMedium?.copyWith(
                    color: fc.remaining < 0 ? Theme.of(context).colorScheme.error : null,
                    fontWeight: FontWeight.bold,
                  ),
                )
              else
                FilledButton.tonal(onPressed: _editSalary, child: const Text('Informe o salário')),
              const Divider(height: 24),
              _AmountRow(
                label: 'Salário líquido mensal',
                value: hasSalary ? brl(fc.salary) : '—',
                trailing: IconButton(
                  key: const Key('editSalary'),
                  tooltip: 'Alterar salário',
                  icon: const Icon(Icons.edit, size: 20),
                  onPressed: _editSalary,
                ),
              ),
              _AmountRow(label: 'Gastos do mês', value: brl(fc.total), valueKey: const Key('total')),
            ],
          ),
        ),
      ),
      const _SectionTitle('Detalhamento dos gastos do mês'),
      Card(
        child: Column(
          children: [
            for (final l in fc.lines)
              ListTile(
                title: Text(l.estimate ? '${l.label} (estimativa)' : l.label),
                subtitle: Text(l.detail),
                trailing: Text(brl(l.amount), style: text.bodyLarge),
              ),
          ],
        ),
      ),
      _SectionTitle(
        'Itens do mês: ${fc.itemsCount} · ${brl(fc.itemsTotal)}'
        '${fc.ignoredTotal != 0 ? ' (+ ${brl(fc.ignoredTotal)} em "Não contar")' : ''}',
      ),
      if (fc.items.isEmpty)
        const Card(child: ListTile(title: Text('Nenhum gasto lançado neste mês.')))
      else
        Card(child: Column(children: [for (final t in fc.items) _ItemTile(t, accounts[t.accountId])])),
    ];
  }

  Future<void> _editSalary() async {
    final current = ref.read(salaryProvider).value;
    final value = await showDialog<_SalaryInput>(
      context: context,
      builder: (_) => _SalaryDialog(initial: current),
    );
    if (value != null) await ref.read(salaryProvider.notifier).save(value.amount);
  }
}

/// Linha "Última sincronização" no topo; toque abre o log.
class _SyncStatus extends ConsumerWidget {
  const _SyncStatus({required this.syncing, required this.onTap});

  final bool syncing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final last = ref.watch(lastSyncProvider).value;
    final small = Theme.of(context).textTheme.bodySmall;
    if (last == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(syncing ? 'Sincronizando pela primeira vez…' : 'Ainda não sincronizado.', style: small),
      );
    }
    final (icon, color) = syncStatusIcon(context, last.status);
    final n = last.errors.length;
    final notes = n == 0 ? '' : ' · $n aviso${n > 1 ? 's' : ''}';
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${last.status == SyncStatus.error ? 'Falhou' : 'Atualizado'} em '
                '${shortDateTime(last.finishedAt)}$notes',
                style: small,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({required this.label, required this.value, this.trailing, this.valueKey});

  final String label;
  final String value;
  final Widget? trailing;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 40,
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(value, key: valueKey, style: Theme.of(context).textTheme.titleMedium),
        ?trailing,
      ],
    ),
  );
}

/// Um gasto lançado no mês. "Não contar" aparece riscado e fora dos totais.
class _ItemTile extends StatelessWidget {
  const _ItemTile(this.t, this.account);

  final ClassifiedTx t;
  final Account? account;

  @override
  Widget build(BuildContext context) {
    final strike = t.isIgnored ? const TextStyle(decoration: TextDecoration.lineThrough) : null;
    final n = t.tx.installmentNumber;
    final parts = [
      '${t.localDate.substring(8, 10)}/${t.localDate.substring(5, 7)}',
      accountLabel(t.accountType, account?.name ?? ''),
      if (n != null && t.isInstallment) 'parcela $n/${t.tx.totalInstallments ?? '?'}',
      t.categoryPt,
      if (t.status == 'PENDING') 'pendente',
    ];
    return ListTile(
      dense: true,
      title: Text(t.description, style: strike),
      subtitle: Text(parts.join(' · ')),
      trailing: Text(brl(t.value), style: strike),
    );
  }
}

class _SalaryInput {
  const _SalaryInput(this.amount);

  final double? amount;
}

class _SalaryDialog extends StatefulWidget {
  const _SalaryDialog({this.initial});

  final double? initial;

  @override
  State<_SalaryDialog> createState() => _SalaryDialogState();
}

class _SalaryDialogState extends State<_SalaryDialog> {
  late final _ctrl = TextEditingController(
    text: widget.initial == null ? '' : brl(widget.initial!).replaceFirst('R\$ ', ''),
  );
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return Navigator.of(context).pop(const _SalaryInput(null));
    final v = parseBrl(text);
    if (v == null) return setState(() => _error = 'Digite um valor, ex.: 5.000,00');
    Navigator.of(context).pop(_SalaryInput(v));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Salário líquido mensal'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const Key('salaryField'),
          controller: _ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(prefixText: 'R\$ ', hintText: '5.000,00', errorText: _error),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 8),
        const Text('Vale para todos os meses até você mudar. Deixe em branco para apagar.'),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
      FilledButton(onPressed: _save, child: const Text('Salvar')),
    ],
  );
}
