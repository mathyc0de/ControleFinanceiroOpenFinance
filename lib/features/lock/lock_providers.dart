/// Bloqueio do app com a biometria ou o PIN do aparelho.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/report.dart';
import '../../data/device_auth.dart';

/// Bloqueio ligado? Desligado por padrão.
final lockEnabledProvider = AsyncNotifierProvider<LockEnabledNotifier, bool>(LockEnabledNotifier.new);

class LockEnabledNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.watch(databaseProvider).lockEnabled();

  /// Liga (depois de confirmar com a biometria/PIN) ou desliga. Devolve a mensagem de
  /// erro para mostrar, ou null se deu certo (ou se a pessoa cancelou).
  Future<String?> set(bool on) async {
    if (on) {
      final auth = ref.read(deviceAuthProvider);
      if (!await auth.isSupported()) {
        return 'Este aparelho não tem biometria nem PIN, padrão ou senha configurados.';
      }
      try {
        if (!await auth.authenticate('Confirme para ligar o bloqueio do app')) return null;
      } on DeviceAuthException catch (e) {
        return e.message;
      }
    }
    try {
      await ref.read(databaseProvider).setLockEnabled(on);
    } on Object catch (e, st) {
      reportError('bloqueio', e, st);
      return 'Não foi possível salvar a preferência. Tente de novo.';
    }
    state = AsyncData(on);
    return null;
  }
}
