import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/device_auth.dart';
import '../../ui/design.dart';
import 'lock_providers.dart';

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

  /// Erro ao ler a preferência conta como ligado: na dúvida, trava.
  bool get _enabled {
    final v = ref.read(lockEnabledProvider);
    return v.value ?? v.hasError;
  }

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
        if (_locked == true) unawaited(_unlock());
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
    if (_locked == null && (enabled.hasValue || enabled.hasError)) {
      // erro ao ler a preferência: trava (o bloqueio pode estar ligado); o desbloqueio
      // libera direto se o aparelho não tiver biometria nem PIN
      _locked = enabled.value ?? true;
      if (_locked!) WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
    }
    final hidden = _locked ?? true;
    return Stack(
      children: [
        Offstage(
          offstage: hidden,
          child: TickerMode(enabled: !hidden, child: widget.child),
        ),
        if (_locked == true) _LockScreen(busy: _authenticating, error: _error, onUnlock: _unlock),
        if (_covered && _locked != true) const _PrivacyCover(),
        if (_locked == null) ColoredBox(color: context.colors.bgGrouped, child: const SizedBox.expand()),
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
    final c = context.colors;
    return Scaffold(
      key: const Key('lockScreen'),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.xxxl, AppSpace.xxxl, AppSpace.xxxl, AppSpace.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const _LockGlyph(),
                const SizedBox(height: AppSpace.xl),
                Text(
                  'Controle Financeiro bloqueado',
                  style: AppText.title2.copyWith(color: c.label),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpace.sm),
                Text(
                  'Use a biometria ou o PIN do aparelho.',
                  style: AppText.subheadline.copyWith(color: c.labelSecondary),
                  textAlign: TextAlign.center,
                ),
                if (error != null) ...[
                  const SizedBox(height: AppSpace.md),
                  Text(
                    error!,
                    style: AppText.subheadline.copyWith(color: c.negative),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: AppSpace.xxxl),
                FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(220, 50), textStyle: AppText.headline),
                  onPressed: busy ? null : onUnlock,
                  icon: const Icon(Icons.lock_open_rounded, size: 22),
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

/// O cadeado num círculo verde-azulado claro.
class _LockGlyph extends StatelessWidget {
  const _LockGlyph();

  @override
  Widget build(BuildContext context) => Container(
    width: 76,
    height: 76,
    decoration: BoxDecoration(color: context.colors.accentFill, shape: BoxShape.circle),
    child: Icon(Icons.lock_rounded, size: 40, color: context.colors.accent),
  );
}

/// Tela neutra enquanto o app está inativo (sem valores na miniatura do sistema).
class _PrivacyCover extends StatelessWidget {
  const _PrivacyCover();

  @override
  Widget build(BuildContext context) => ColoredBox(
    key: const Key('privacyCover'),
    color: context.colors.bgGrouped,
    child: const Center(child: _LockGlyph()),
  );
}
