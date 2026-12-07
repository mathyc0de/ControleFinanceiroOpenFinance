/// Cores do app: os tokens semânticos do tema claro e do escuro.
library;

import 'package:material_ui/material_ui.dart';

/// Cores semânticas (espelham as do iOS), com o verde-azulado do app como destaque.
/// Texto secundário e destaque com contraste de pelo menos 4,5:1 sobre os fundos.
/// Um verde só (`positive`) para "confere" e para as entradas do gráfico; o laranja
/// (`warning`) fica só para avisos.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.accent,
    required this.onAccent,
    required this.accentFill,
    required this.bgGrouped,
    required this.bgElevated,
    required this.bgTertiary,
    required this.label,
    required this.labelSecondary,
    required this.labelTertiary,
    required this.separator,
    required this.separatorOpaque,
    required this.fill,
    required this.fillSecondary,
    required this.segmentSelected,
    required this.materialBar,
    required this.positive,
    required this.warning,
    required this.warningFill,
    required this.negative,
    required this.negativeFill,
    required this.chartSpent,
    required this.chartIncome,
    required this.glassShadow,
  });

  final Color accent;
  final Color onAccent;
  final Color accentFill;
  final Color bgGrouped;
  final Color bgElevated;
  final Color bgTertiary;
  final Color label;
  final Color labelSecondary;
  final Color labelTertiary;
  final Color separator;
  final Color separatorOpaque;
  final Color fill;
  final Color fillSecondary;
  final Color segmentSelected;
  final Color materialBar;
  final Color positive;
  final Color warning;
  final Color warningFill;
  final Color negative;
  final Color negativeFill;
  final Color chartSpent;
  final Color chartIncome;
  final Color glassShadow;

  static const light = AppColors(
    accent: Color(0xFF006B62),
    onAccent: Color(0xFFFFFFFF),
    accentFill: Color(0x1F006B62),
    bgGrouped: Color(0xFFF2F2F7),
    bgElevated: Color(0xFFFFFFFF),
    bgTertiary: Color(0xFFF2F2F7),
    label: Color(0xFF000000),
    labelSecondary: Color(0xFF5E5E63),
    labelTertiary: Color(0xFF8E8E93),
    separator: Color(0x4A3C3C43),
    separatorOpaque: Color(0xFFC6C6C8),
    fill: Color(0x33787880),
    fillSecondary: Color(0x1F767680),
    segmentSelected: Color(0xFFFFFFFF),
    materialBar: Color(0xB8FFFFFF),
    positive: Color(0xFF1E7B34),
    warning: Color(0xFFC93400),
    warningFill: Color(0x24FF9500),
    negative: Color(0xFFD70015),
    negativeFill: Color(0x1FFF3B30),
    chartSpent: Color(0xFF007AFF),
    chartIncome: Color(0xFF1E7B34),
    glassShadow: Color(0x1F000000),
  );

  static const dark = AppColors(
    accent: Color(0xFF40C8B8),
    onAccent: Color(0xFF00302B),
    accentFill: Color(0x2E40C8B8),
    bgGrouped: Color(0xFF000000),
    bgElevated: Color(0xFF1C1C1E),
    bgTertiary: Color(0xFF2C2C2E),
    label: Color(0xFFFFFFFF),
    labelSecondary: Color(0xFF98989D),
    labelTertiary: Color(0xFF6E6E73),
    separator: Color(0x99545458),
    separatorOpaque: Color(0xFF38383A),
    fill: Color(0x5C787880),
    fillSecondary: Color(0x3D767680),
    segmentSelected: Color(0xFF636366),
    materialBar: Color(0xB81C1C1E),
    positive: Color(0xFF30D158),
    warning: Color(0xFFFF9F0A),
    warningFill: Color(0x33FF9F0A),
    negative: Color(0xFFFF453A),
    negativeFill: Color(0x33FF453A),
    chartSpent: Color(0xFF0A84FF),
    chartIncome: Color(0xFF30D158),
    glassShadow: Color(0x80000000),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) => other == null || t < 0.5 ? this : other;
}

extension AppColorsOf on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
