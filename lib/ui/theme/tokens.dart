/// Medidas do app: espaçamentos e raios de canto. As telas usam estes nomes, não
/// números soltos, para tudo ficar no mesmo ritmo.
library;

/// Espaçamentos (múltiplos de 4, com o 2 para ajustes finos).
abstract final class AppSpace {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  /// Margem vertical de uma linha de lista (a do iOS: 11 + 22 de texto + 11 = 44).
  static const double row = 11;
}

/// Raios de canto.
abstract final class AppRadius {
  /// Barras finas (gráfico de categorias, progresso).
  static const double bar = 4;

  /// Ícones em quadrado, tooltips.
  static const double sm = 8;

  /// Campos, menus.
  static const double md = 12;

  /// Cartões e seções.
  static const double lg = 20;

  /// Alertas e folhas.
  static const double xl = 28;

  /// Cápsula: o canto vira meia altura (selos, barra de abas, pontos de legenda).
  static const double capsule = 999;
}

/// Alvo de toque mínimo (Material: 48 dp).
const double minTapTarget = 48;
