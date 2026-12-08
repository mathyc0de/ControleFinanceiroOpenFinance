/// Mantém o ícone do app ("anel do mês") no nível do que resta do salário.
library;

import 'dart:async';

import '../../data/app_icon.dart';
import '../../domain/domain.dart';

/// Guarda o nível que o ícone deve ter e o aplica no momento que a plataforma aceita:
/// na hora no iOS, ao ir para o segundo plano no Android. Não repete um nível já aplicado.
class AppIconSync {
  AppIconSync(this._icon);

  final AppIcon _icon;
  int? _wanted;
  int? _applied;

  /// O mês mudou: calcula o nível novo (sem salário, nada muda).
  void update(MonthForecast? month) {
    if (month == null) return;
    final level = iconLevelFor(remaining: month.remaining, salary: month.salary);
    if (level == null) return;
    _wanted = level;
    if (!_icon.changesInBackground) _apply();
  }

  /// O app foi para o segundo plano.
  void onBackground() {
    if (_icon.changesInBackground) _apply();
  }

  void _apply() {
    final level = _wanted;
    if (level == null || level == _applied) return;
    _applied = level;
    unawaited(_icon.setLevel(level));
  }
}
