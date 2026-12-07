/// Tipografia do app: os estilos de texto do iOS e os algarismos tabulares.
library;

import 'package:material_ui/material_ui.dart';

/// Algarismos de largura fixa: colunas de valores alinhadas.
const tabular = [FontFeature.tabularFigures()];

/// Estilos de texto do iOS (tamanho, peso e espaçamento do SF).
abstract final class AppText {
  static const largeTitle = TextStyle(fontSize: 34, height: 41 / 34, fontWeight: FontWeight.w700, letterSpacing: 0.4);
  static const title1 = TextStyle(fontSize: 28, height: 34 / 28, fontWeight: FontWeight.w700, letterSpacing: 0.38);
  static const title2 = TextStyle(fontSize: 22, height: 28 / 22, fontWeight: FontWeight.w600, letterSpacing: -0.26);
  static const title3 = TextStyle(fontSize: 20, height: 25 / 20, fontWeight: FontWeight.w600, letterSpacing: -0.45);
  static const headline = TextStyle(fontSize: 17, height: 22 / 17, fontWeight: FontWeight.w600, letterSpacing: -0.43);
  static const body = TextStyle(fontSize: 17, height: 22 / 17, fontWeight: FontWeight.w400, letterSpacing: -0.43);
  static const callout = TextStyle(fontSize: 16, height: 21 / 16, fontWeight: FontWeight.w400, letterSpacing: -0.31);
  static const subheadline = TextStyle(
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.23,
  );
  static const footnote = TextStyle(fontSize: 13, height: 18 / 13, fontWeight: FontWeight.w400, letterSpacing: -0.08);
  static const caption1 = TextStyle(fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w400);
  static const caption2 = TextStyle(fontSize: 11, height: 13 / 11, fontWeight: FontWeight.w400, letterSpacing: 0.06);

  /// "Resta no mês".
  static const amountHero = TextStyle(
    fontSize: 40,
    height: 46 / 40,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.37,
    fontFeatures: tabular,
  );
}
