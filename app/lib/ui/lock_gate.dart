import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/device_auth.dart';
import '../providers.dart';

/// Com o bloqueio ligado, cobre o app inteiro (todas as rotas, diálogos e folhas) ao
/// abrir e sempre que ele vai para o segundo plano, até a biometria/PIN do aparelho.
class LockGate extends ConsumerStatefulWidget {
  const LockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate> with WidgetsBindingObserver {
  bool? _locked; // null: ainda lendo a preferência
  bool _authenticating = false;
  String? _error;

  /// Cobre o conteúdo enquanto o app está inativo (seletor de apps, cortina de
  /// notificações): a miniatura do sistema não mostra valores. Sem pedir nada na volta.
  bool _covered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  bool get _enabled => ref.read(lockEnabledProvider).value ?? false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // o próprio diálogo de biometria/PIN tira o app do primeiro plano: ignora
    if (_authenticating || !_enabled) return;
    switch (state) {
      case AppLifecycleState.inactive:
        setState(() => _covered = true);
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        // sem quadros em segundo plano: a tela de bloqueio aparece na volta
        _locked = true;
        _error = null;
      case AppLifecycleState.resumed:
        setState(() => _covered = false);
        if (_locked == true) _unlock();
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _unlock() async {
    if (_authenticating) return;
    final auth = ref.read(deviceAuthProvider);
    setState(() {
      _authenticating = true;
      _error = null;
    });
    try {
      // sem nenhum bloqueio no aparelho não há como proteger o app: libera
      final ok = !await auth.isSupported() || await auth.authenticate('Desbloqueie para ver suas finanças');
      if (ok && mounted) setState(() => _locked = false);
    } on DeviceAuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _authenticating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = ref.watch(lockEnabledProvider);
    if (_locked == null && enabled.hasValue) {
      _locked = enabled.value!;
      if (_locked!) WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
    }
    final hidden = _locked ?? !enabled.hasError; // erro ao ler: não trava o app
    return Stack(
      children: [
        Offstage(
          offstage: hidden,
          child: TickerMode(enabled: !hidden, child: widget.child),
        ),
        if (_locked == true) _LockScreen(busy: _authenticating, error: _error, onUnlock: _unlock),
        if (_covered && _locked != true) const _PrivacyCover(),
        if (_locked == null && !enabled.hasError) const ColoredBox(color: Colors.white, child: SizedBox.expand()),
      ],
    );
  }
}

class _LockScreen extends StatelessWidget {
  const _LockScreen({required this.busy, required this.error, required this.onUnlock});

  final bool busy;
  final String? error;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      key: const Key('lockScreen'),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline, size: 64, color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 16),
                Text('Controle Financeiro bloqueado', style: text.titleLarge, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                const Text('Use a biometria ou o PIN do aparelho.', textAlign: TextAlign.center),
                if (error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    error!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: busy ? null : onUnlock,
                  icon: const Icon(Icons.fingerprint),
                  label: const Text('Desbloquear'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tela neutra enquanto o app está inativo (sem valores na miniatura do sistema).
class _PrivacyCover extends StatelessWidget {
  const _PrivacyCover();

  @override
  Widget build(BuildContext context) => ColoredBox(
    key: const Key('privacyCover'),
    color: Theme.of(context).colorScheme.surface,
    child: Center(child: Icon(Icons.lock_outline, size: 64, color: Theme.of(context).colorScheme.primary)),
  );
}
