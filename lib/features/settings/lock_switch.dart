import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/design.dart';
import '../lock/lock_providers.dart';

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
    return ToggleRow(
      key: const Key('lockSwitch'),
      icon: Icons.lock_rounded,
      title: 'Bloquear o app',
      subtitle: _error ?? 'Pede a biometria ou o PIN do aparelho ao abrir e ao voltar para o app.',
      error: _error != null,
      value: on,
      onChanged: _busy ? null : _toggle,
    );
  }
}
