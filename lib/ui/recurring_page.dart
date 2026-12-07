import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/connection_check.dart';
import '../domain/domain.dart';
import '../providers.dart';
import 'design.dart';
import 'widgets.dart';

/// Lista das cobranças recorrentes (#16), com criar, editar e apagar.
class RecurringsPage extends ConsumerWidget {
  const RecurringsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(localDataProvider);
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recorrentes'),
        actions: [
          IconButton(
            tooltip: 'Nova recorrente',
            icon: const Icon(Icons.add_rounded, size: 22),
            style: IconButton.styleFrom(backgroundColor: c.fillSecondary, fixedSize: const Size(36, 36)),
            onPressed: () => openRecurringForm(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: switch (data) {
        AsyncData(value: final d) when d.recurrings.isEmpty => ListView(
          padding: const EdgeInsets.fromLTRB(32, 48, 32, 32),
          children: [
            const Center(child: IconTile(Icons.event_repeat_rounded)),
            const SizedBox(height: 16),
            Text(
              'Nenhuma recorrente ainda.\n\n'
              'Uma recorrente (assinatura, aluguel, plano) entra prevista na fatura aberta do cartão '
              'ou no mês da conta até a cobrança real chegar; aí vale o valor real.\n\n'
              'Crie uma aqui ou toque numa transação e escolha "Marcar como recorrente".',
              textAlign: TextAlign.center,
              style: AppText.subheadline.copyWith(color: c.labelSecondary),
            ),
            const SizedBox(height: 24),
            Center(
              child: OutlinedButton.icon(
                onPressed: () => openRecurringForm(context),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('Nova recorrente'),
              ),
            ),
          ],
        ),
        AsyncData(value: final d) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            Section(
              footer: 'A cobrança real substitui a prevista quando chega.',
              children: [
                for (final r in d.recurrings)
                  ListTile(
                    key: Key('recurring-${r.id}'),
                    leading: IconTile(r.isCard ? Icons.credit_card_rounded : Icons.account_balance_rounded),
                    title: Text(r.name),
                    subtitle: Text(
                      '${d.accounts[r.accountId] == null ? 'conta removida' : accountLabel(r.accountType, d.accounts[r.accountId]!.name)}'
                      ' · reconhece "${r.matchText}"',
                    ),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [Text(brl(r.amount)), const Chevron()]),
                    onTap: () => openRecurringForm(context, editing: r),
                  ),
              ],
            ),
          ],
        ),
        AsyncError(:final error) => Center(child: Text('Erro ao ler os dados: $error')),
        _ => const Center(child: Spinner()),
      },
    );
  }
}

/// Abre o formulário: nova recorrente, a partir de uma transação (`from`) ou edição.
Future<void> openRecurringForm(BuildContext context, {Recurring? editing, ClassifiedTx? from}) => Navigator.of(context)
    .push(
      MaterialPageRoute<void>(
        builder: (_) => RecurringFormPage(editing: editing, from: from),
      ),
    );

class RecurringFormPage extends ConsumerStatefulWidget {
  const RecurringFormPage({super.key, this.editing, this.from});

  final Recurring? editing;
  final ClassifiedTx? from;

  @override
  ConsumerState<RecurringFormPage> createState() => _RecurringFormPageState();
}

class _RecurringFormPageState extends ConsumerState<RecurringFormPage> {
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late final TextEditingController _match;
  String? _accountId;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    final t = widget.from;
    final match = e?.matchText ?? (t == null ? '' : defaultMatchText(t));
    _name = TextEditingController(text: e?.name ?? match);
    _amount = TextEditingController(
      text: e != null
          ? _plain(e.amount)
          : t != null
          ? _plain(t.value.abs())
          : '',
    );
    _match = TextEditingController(text: match);
    _accountId = e?.accountId ?? t?.accountId;
    _match.addListener(() => setState(() {}));
  }

  static String _plain(double v) => brl(v).replaceFirst('R\$ ', '');

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _match.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final amount = parseBrl(_amount.text);
    final match = _match.text.trim();
    final error = name.isEmpty
        ? 'Informe o nome.'
        : amount == null || amount <= 0
        ? 'Informe o valor, ex.: 39,90'
        : _accountId == null
        ? 'Escolha o cartão ou a conta.'
        : foldText(match).length < 3
        ? 'O texto de reconhecimento precisa de pelo menos 3 letras.'
        : null;
    if (error != null) return setState(() => _error = error);
    await ref
        .read(markActionsProvider)
        .saveRecurring(
          id: widget.editing?.id,
          name: name,
          amount: amount!,
          accountId: _accountId!,
          matchText: match,
          sourceTxId: widget.from?.id,
        );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AppAlert(
        title: 'Apagar recorrente?',
        message: '"${widget.editing!.name}" deixa de aparecer prevista. As transações reais não mudam.',
        actions: [
          TextButton(style: grayButton(c), onPressed: () => Navigator.of(c).pop(false), child: const Text('Cancelar')),
          FilledButton(
            style: destructiveButton(c),
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('Apagar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(markActionsProvider).deleteRecurring(widget.editing!.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(localDataProvider).value;
    final accounts = [...?data?.accounts.values]..sort((a, b) => a.type.compareTo(b.type));
    final probe = _accountId == null
        ? null
        : Recurring(
            id: 0,
            name: '',
            amount: 0,
            accountId: _accountId!,
            accountType: data?.accounts[_accountId]?.type ?? '',
            matchText: _match.text,
          );
    final matches = probe == null || data == null
        ? const <ClassifiedTx>[]
        : data.txs.where((t) => matchesRecurring(t, probe)).toList();
    final last = matches.isEmpty ? null : matches.reduce((a, b) => a.localDate.compareTo(b.localDate) >= 0 ? a : b);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.editing == null ? 'Nova recorrente' : 'Editar recorrente'),
        actions: [
          if (widget.editing != null)
            IconButton(
              tooltip: 'Apagar',
              icon: Icon(Icons.delete_rounded, color: context.colors.negative),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          TextField(
            key: const Key('recName'),
            controller: _name,
            decoration: const InputDecoration(labelText: 'Nome', hintText: 'ex.: Streaming, Aluguel'),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('recAmount'),
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontFeatures: tabular),
            decoration: const InputDecoration(labelText: 'Valor previsto', prefixText: 'R\$ '),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: const Key('recAccount'),
            initialValue: accounts.any((a) => a.id == _accountId) ? _accountId : null,
            decoration: const InputDecoration(labelText: 'Cartão ou conta'),
            borderRadius: BorderRadius.circular(12),
            icon: const Icon(Icons.unfold_more_rounded),
            items: [for (final a in accounts) DropdownMenuItem(value: a.id, child: Text(accountLabel(a.type, a.name)))],
            onChanged: (v) => setState(() => _accountId = v),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('recMatch'),
            controller: _match,
            decoration: const InputDecoration(
              labelText: 'Texto que reconhece a cobrança',
              helperText: 'A cobrança real é a que tem este texto na descrição ou no favorecido.',
              helperMaxLines: 2,
            ),
          ),
          const SizedBox(height: 12),
          if (probe != null && foldText(_match.text).length >= 3)
            Text(
              matches.isEmpty
                  ? 'Nenhuma transação desta conta tem esse texto ainda.'
                  : 'Reconhece ${matches.length} ${matches.length == 1 ? 'transação' : 'transações'}; '
                        'a última em ${shortDate(last!.localDate)}: ${last.description} (${brl(last.value)}).',
              key: const Key('recPreview'),
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.start,
            ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: AppText.subheadline.copyWith(color: context.colors.negative)),
          ],
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50), textStyle: AppText.headline),
            onPressed: _save,
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }
}
