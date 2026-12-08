import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/report.dart';
import '../../domain/domain.dart';
import '../../ui/design.dart';
import '../../ui/format.dart';
import '../transactions/ledger_providers.dart';
import 'recurring_actions.dart';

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
          ? plainAmount(e.amount)
          : t != null
          ? plainAmount(t.value.abs())
          : '',
    );
    _match = TextEditingController(text: match);
    _accountId = e?.accountId ?? t?.accountId;
    _match.addListener(() => setState(() {}));
  }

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
    final error = validateRecurring(name: name, amount: amount, accountId: _accountId, matchText: match);
    if (error != null) return setState(() => _error = error);
    final actions = ref.read(recurringActionsProvider);
    final messenger = ScaffoldMessenger.of(context);
    final before = widget.editing;
    final int id;
    try {
      id = await actions.save(
        id: widget.editing?.id,
        name: name,
        amount: amount!,
        accountId: _accountId!,
        matchText: match,
        sourceTxId: widget.from?.id,
      );
    } on Object catch (e, st) {
      reportError('salvar recorrente', e, st);
      if (mounted) setState(() => _error = 'Não foi possível salvar. Tente de novo.');
      return;
    }
    if (mounted) Navigator.of(context).pop();
    showUndoSnackBar(
      messenger,
      before == null ? 'Recorrente "$name" criada.' : 'Recorrente "$name" alterada.',
      () async => before == null ? await actions.delete(id) : await actions.restore(before),
    );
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
    if (ok != true || !mounted) return;
    final actions = ref.read(recurringActionsProvider);
    final messenger = ScaffoldMessenger.of(context);
    final deleted = widget.editing!;
    try {
      await actions.delete(deleted.id);
    } on Object catch (e, st) {
      reportError('apagar recorrente', e, st);
      if (mounted) setState(() => _error = 'Não foi possível apagar. Tente de novo.');
      return;
    }
    if (mounted) Navigator.of(context).pop();
    showUndoSnackBar(messenger, 'Recorrente "${deleted.name}" apagada.', () => actions.restore(deleted, asNew: true));
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(localDataProvider).value;
    final accounts = [...?data?.accounts.values]..sort((a, b) => a.type.compareTo(b.type));
    final matches = _accountId == null || data == null
        ? const <ClassifiedTx>[]
        : recurringMatches(data.txs, _accountId!, _match.text);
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
        padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.sm, AppSpace.lg, AppSpace.xxxl),
        children: [
          TextField(
            key: const Key('recName'),
            controller: _name,
            decoration: const InputDecoration(labelText: 'Nome', hintText: 'ex.: Streaming, Aluguel'),
          ),
          const SizedBox(height: AppSpace.md),
          TextField(
            key: const Key('recAmount'),
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontFeatures: tabular),
            decoration: const InputDecoration(labelText: 'Valor previsto', prefixText: 'R\$ '),
          ),
          const SizedBox(height: AppSpace.md),
          DropdownButtonFormField<String>(
            key: const Key('recAccount'),
            initialValue: accounts.any((a) => a.id == _accountId) ? _accountId : null,
            decoration: const InputDecoration(labelText: 'Cartão ou conta'),
            borderRadius: BorderRadius.circular(AppRadius.md),
            icon: const Icon(Icons.unfold_more_rounded),
            items: [for (final a in accounts) DropdownMenuItem(value: a.id, child: Text(accountLabel(a.type, a.name)))],
            onChanged: (v) => setState(() => _accountId = v),
          ),
          const SizedBox(height: AppSpace.md),
          TextField(
            key: const Key('recMatch'),
            controller: _match,
            decoration: const InputDecoration(
              labelText: 'Texto que reconhece a cobrança',
              helperText: 'A cobrança real é a que tem este texto na descrição ou no favorecido.',
              helperMaxLines: 2,
            ),
          ),
          const SizedBox(height: AppSpace.md),
          if (_accountId != null && isUsableMatchText(_match.text))
            Text(
              matches.isEmpty
                  ? 'Nenhuma transação desta conta tem esse texto ainda.'
                  : 'Reconhece ${plural(matches.length, 'transação', 'transações')}; '
                        'a última em ${shortDate(last!.localDate)}: ${last.description} (${brl(last.value)}).',
              key: const Key('recPreview'),
              style: AppText.footnote.copyWith(color: context.colors.labelSecondary),
              textAlign: TextAlign.start,
            ),
          if (_error != null) ...[
            const SizedBox(height: AppSpace.md),
            Text(_error!, style: AppText.subheadline.copyWith(color: context.colors.negative)),
          ],
          const SizedBox(height: AppSpace.xxl),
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
