/// Erros inesperados: a tela mostra uma mensagem simples; o detalhe vai para o console
/// em debug.
library;

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

void reportError(String where, Object error, [StackTrace? stack]) {
  if (kDebugMode) debugPrint('$where: $error${stack == null ? '' : '\n$stack'}');
}
