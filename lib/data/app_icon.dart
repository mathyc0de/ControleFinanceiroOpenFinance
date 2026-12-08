/// Troca do ícone do app entre os níveis do "anel do mês" (25, 50, 75 e 100%).
///
/// Android: cada nível é um `activity-alias` no AndroidManifest, e a troca liga um e desliga
/// os outros. Feita com o app aberto, alguns launchers fecham o app ou recarregam a tela
/// inicial, então ela só acontece quando o app vai para o segundo plano.
/// iOS: ícones alternativos (`setAlternateIconName`), que só trocam com o app aberto, e o
/// sistema avisa a pessoa a cada troca.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

abstract class AppIcon {
  /// true: aplicar a troca só quando o app sai da tela (Android); false: na hora (iOS).
  bool get changesInBackground;

  /// Põe o ícone no nível dado (um de `iconLevels`). Sem efeito se já estiver nele; uma
  /// falha da plataforma é ignorada (o ícone é só um enfeite).
  Future<void> setLevel(int level);
}

class PlatformAppIcon implements AppIcon {
  static const _channel = MethodChannel('financasync/app_icon');

  @override
  bool get changesInBackground => defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> setLevel(int level) async {
    try {
      await _channel.invokeMethod<void>('setLevel', level);
    } on PlatformException catch (e) {
      debugPrint('ícone do app: $e');
    } on MissingPluginException {
      // plataforma sem troca de ícone (ex.: testes)
    }
  }
}
