/// Sistema visual do app (v2, estilo Apple): tokens de cor, tema claro e escuro e as
/// peças comuns — seção agrupada, título grande, barra de abas flutuante, selos,
/// interruptor e controle segmentado.
library;

import 'dart:ui' show FontFeature, ImageFilter;

import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoActivityIndicator, CupertinoPageTransitionsBuilder, CupertinoSwitch;
import 'package:material_ui/material_ui.dart';

/// Cores semânticas (espelham as do iOS), com o verde-azulado do app como destaque.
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
    required this.positiveFill,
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
  final Color positiveFill;
  final Color warning;
  final Color warningFill;
  final Color negative;
  final Color negativeFill;
  final Color chartSpent;
  final Color chartIncome;
  final Color glassShadow;

  static const light = AppColors(
    accent: Color(0xFF007D72),
    onAccent: Color(0xFFFFFFFF),
    accentFill: Color(0x1F007D72),
    bgGrouped: Color(0xFFF2F2F7),
    bgElevated: Color(0xFFFFFFFF),
    bgTertiary: Color(0xFFF2F2F7),
    label: Color(0xFF000000),
    labelSecondary: Color(0xFF6E6E73),
    labelTertiary: Color(0xFF8E8E93),
    separator: Color(0x4A3C3C43),
    separatorOpaque: Color(0xFFC6C6C8),
    fill: Color(0x33787880),
    fillSecondary: Color(0x1F767680),
    segmentSelected: Color(0xFFFFFFFF),
    materialBar: Color(0xB8FFFFFF),
    positive: Color(0xFF248A3D),
    positiveFill: Color(0xFF34C759),
    warning: Color(0xFFC93400),
    warningFill: Color(0x24FF9500),
    negative: Color(0xFFD70015),
    negativeFill: Color(0x1FFF3B30),
    chartSpent: Color(0xFF007AFF),
    chartIncome: Color(0xFFC75C00),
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
    positiveFill: Color(0xFF30D158),
    warning: Color(0xFFFF9F0A),
    warningFill: Color(0x33FF9F0A),
    negative: Color(0xFFFF453A),
    negativeFill: Color(0x33FF453A),
    chartSpent: Color(0xFF0A84FF),
    chartIncome: Color(0xFFFF9F0A),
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

/// Tema do app no modo claro ou escuro.
ThemeData appTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? AppColors.dark : AppColors.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.accent,
    onPrimary: c.onAccent,
    primaryContainer: Color.alphaBlend(c.accentFill, c.bgElevated),
    onPrimaryContainer: c.accent,
    secondary: c.accent,
    onSecondary: c.onAccent,
    secondaryContainer: Color.alphaBlend(c.accentFill, c.bgElevated),
    onSecondaryContainer: c.accent,
    error: c.negative,
    onError: const Color(0xFFFFFFFF),
    errorContainer: Color.alphaBlend(c.negativeFill, c.bgElevated),
    onErrorContainer: c.label,
    surface: c.bgElevated,
    onSurface: c.label,
    onSurfaceVariant: c.labelSecondary,
    surfaceContainerLowest: c.bgElevated,
    surfaceContainerLow: c.bgElevated,
    surfaceContainer: c.bgElevated,
    surfaceContainerHigh: c.bgElevated,
    surfaceContainerHighest: Color.alphaBlend(c.fill, c.bgElevated),
    outline: c.separatorOpaque,
    outlineVariant: c.separatorOpaque,
    inverseSurface: brightness == Brightness.dark ? c.bgTertiary : const Color(0xFF1C1C1E),
    onInverseSurface: const Color(0xFFFFFFFF),
    shadow: const Color(0xFF000000),
    scrim: const Color(0x66000000),
    surfaceTint: const Color(0x00000000),
  );
  TextStyle on(TextStyle s, Color color) => s.copyWith(color: color);
  final textTheme = TextTheme(
    displayLarge: on(AppText.largeTitle, c.label),
    displayMedium: on(AppText.largeTitle, c.label),
    displaySmall: on(AppText.title1, c.label),
    headlineLarge: on(AppText.largeTitle, c.label),
    headlineMedium: on(AppText.title1, c.label),
    headlineSmall: on(AppText.title2, c.label),
    titleLarge: on(AppText.title2, c.label),
    titleMedium: on(AppText.headline, c.label),
    titleSmall: on(AppText.subheadline.copyWith(fontWeight: FontWeight.w600), c.label),
    bodyLarge: on(AppText.body, c.label),
    bodyMedium: on(AppText.body, c.label),
    bodySmall: on(AppText.footnote, c.labelSecondary),
    labelLarge: on(AppText.headline, c.label),
    labelMedium: on(AppText.footnote.copyWith(fontWeight: FontWeight.w600), c.labelSecondary),
    labelSmall: on(AppText.caption1, c.labelSecondary),
  );
  final capsule = WidgetStatePropertyAll<OutlinedBorder>(const StadiumBorder());
  ButtonStyle button(Color bg, Color fg, {TextStyle? text}) => ButtonStyle(
    backgroundColor: WidgetStateProperty.resolveWith(
      (s) => s.contains(WidgetState.disabled) ? bg.withValues(alpha: bg.a * 0.35) : bg,
    ),
    foregroundColor: WidgetStateProperty.resolveWith(
      (s) => s.contains(WidgetState.disabled) ? fg.withValues(alpha: 0.35) : fg,
    ),
    overlayColor: WidgetStatePropertyAll(c.label.withValues(alpha: 0.08)),
    elevation: const WidgetStatePropertyAll(0),
    shadowColor: const WidgetStatePropertyAll(Color(0x00000000)),
    shape: capsule,
    side: const WidgetStatePropertyAll(BorderSide.none),
    minimumSize: const WidgetStatePropertyAll(Size(64, 44)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16)),
    iconSize: const WidgetStatePropertyAll(18),
    textStyle: WidgetStatePropertyAll(text ?? AppText.subheadline.copyWith(fontWeight: FontWeight.w600)),
    splashFactory: NoSplash.splashFactory,
  );
  // borda "underline" sem traço: o rótulo fica dentro do campo preenchido, não sobre a borda
  final fieldBorder = UnderlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none);
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    extensions: [c],
    scaffoldBackgroundColor: c.bgGrouped,
    canvasColor: c.bgGrouped,
    cardColor: c.bgElevated,
    dividerColor: c.separator,
    disabledColor: c.labelTertiary,
    hintColor: c.labelTertiary,
    splashFactory: NoSplash.splashFactory,
    splashColor: const Color(0x00000000),
    highlightColor: c.fillSecondary,
    hoverColor: c.fillSecondary.withValues(alpha: c.fillSecondary.a / 2),
    textTheme: textTheme,
    iconTheme: IconThemeData(color: c.accent, size: 24),
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {for (final p in TargetPlatform.values) p: const CupertinoPageTransitionsBuilder()},
    ),
    appBarTheme: AppBarThemeData(
      backgroundColor: c.bgGrouped,
      foregroundColor: c.accent,
      surfaceTintColor: const Color(0x00000000),
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: on(AppText.headline, c.label),
      iconTheme: IconThemeData(color: c.accent),
      actionsIconTheme: IconThemeData(color: c.accent),
      systemOverlayStyle: brightness == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    ),
    cardTheme: CardThemeData(
      color: c.bgElevated,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: const Color(0x00000000),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      minVerticalPadding: 11,
      minTileHeight: 44,
      minLeadingWidth: 30,
      horizontalTitleGap: 12,
      iconColor: c.accent,
      titleTextStyle: on(AppText.body, c.label),
      subtitleTextStyle: on(AppText.subheadline, c.labelSecondary),
      leadingAndTrailingTextStyle: on(AppText.body, c.label).copyWith(fontFeatures: tabular),
    ),
    dividerTheme: DividerThemeData(color: c.separator, thickness: 0.5, space: 0.5),
    filledButtonTheme: FilledButtonThemeData(style: button(c.accent, c.onAccent)),
    outlinedButtonTheme: OutlinedButtonThemeData(style: button(c.accentFill, c.accent)),
    textButtonTheme: TextButtonThemeData(
      style: button(const Color(0x00000000), c.accent, text: AppText.body).copyWith(
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8)),
        minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? c.labelTertiary : c.accent,
        ),
        overlayColor: WidgetStatePropertyAll(c.fillSecondary),
        splashFactory: NoSplash.splashFactory,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: brightness == Brightness.dark ? c.bgTertiary : c.bgElevated,
      surfaceTintColor: const Color(0x00000000),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: on(AppText.headline, c.label),
      contentTextStyle: on(AppText.footnote, c.labelSecondary),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      insetPadding: const EdgeInsets.symmetric(horizontal: 36, vertical: 24),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.bgGrouped,
      modalBackgroundColor: c.bgGrouped,
      surfaceTintColor: const Color(0x00000000),
      elevation: 0,
      modalElevation: 0,
      showDragHandle: true,
      dragHandleColor: c.labelTertiary.withValues(alpha: 0.5),
      dragHandleSize: const Size(36, 5),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: c.fillSecondary,
      border: fieldBorder,
      enabledBorder: fieldBorder,
      disabledBorder: fieldBorder,
      focusedBorder: fieldBorder,
      errorBorder: fieldBorder,
      focusedErrorBorder: fieldBorder,
      contentPadding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      floatingLabelBehavior: FloatingLabelBehavior.always,
      labelStyle: on(AppText.subheadline, c.labelSecondary),
      floatingLabelStyle: on(AppText.footnote, c.labelSecondary),
      hintStyle: on(AppText.body, c.labelTertiary),
      prefixStyle: on(AppText.body, c.labelSecondary),
      helperStyle: on(AppText.footnote, c.labelSecondary),
      errorStyle: on(AppText.footnote, c.negative),
      helperMaxLines: 3,
      errorMaxLines: 3,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.accent,
      linearTrackColor: c.fill,
      refreshBackgroundColor: c.bgElevated,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: brightness == Brightness.dark ? c.bgTertiary : const Color(0xFF1C1C1E),
      contentTextStyle: AppText.subheadline.copyWith(color: const Color(0xFFFFFFFF)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.bgElevated,
      surfaceTintColor: const Color(0x00000000),
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: on(AppText.body, c.label),
    ),
    expansionTileTheme: ExpansionTileThemeData(
      shape: const Border(),
      collapsedShape: const Border(),
      iconColor: c.labelTertiary,
      collapsedIconColor: c.labelTertiary,
      textColor: c.label,
      collapsedTextColor: c.label,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: c.label.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(8)),
      textStyle: AppText.footnote.copyWith(color: c.bgElevated),
    ),
  );
}

// ---------------------------------------------------------------------------
// Peças

/// Seção agrupada: cabeçalho, um bloco branco de cantos arredondados com as linhas
/// separadas por filetes, e rodapé opcional. Cabeçalho `prominent` quando traz um total.
class Section extends StatelessWidget {
  const Section({
    super.key,
    this.header,
    this.prominent = false,
    this.footer,
    this.padded = false,
    this.separated = true,
    required this.children,
  });

  final String? header;
  final bool prominent;
  final String? footer;
  final bool padded;
  final bool separated;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rows = <Widget>[];
    for (final (i, w) in children.indexed) {
      if (i > 0 && separated && !padded) rows.add(const InsetDivider());
      rows.add(w);
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header != null)
            Padding(
              padding: prominent ? const EdgeInsets.fromLTRB(4, 0, 4, 8) : const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Text(
                header!,
                style: prominent
                    ? (header!.length > 32 ? AppText.headline : AppText.title3).copyWith(color: c.label)
                    : AppText.footnote.copyWith(color: c.labelSecondary),
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(color: c.bgElevated, borderRadius: BorderRadius.circular(20)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Material(
                type: MaterialType.transparency,
                child: Padding(
                  padding: padded ? const EdgeInsets.all(16) : EdgeInsets.zero,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
                ),
              ),
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Text(footer!, style: AppText.footnote.copyWith(color: c.labelSecondary)),
            ),
        ],
      ),
    );
  }
}

/// Filete entre linhas, recuado até o texto.
class InsetDivider extends StatelessWidget {
  const InsetDivider({super.key, this.indent = 16});

  final double indent;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(left: indent),
    child: Container(height: 0.5, color: context.colors.separator),
  );
}

enum Tone { accent, blue, positive, warning, negative, gray }

/// Ícone num quadrado arredondado colorido (início de uma linha).
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.tone = Tone.accent});

  final IconData icon;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg) = switch (tone) {
      Tone.accent => (c.accentFill, c.accent),
      Tone.blue => (c.chartSpent.withValues(alpha: 0.14), c.chartSpent),
      Tone.positive => (c.positive.withValues(alpha: 0.14), c.positive),
      Tone.warning => (c.warningFill, c.warning),
      Tone.negative => (c.negativeFill, c.negative),
      Tone.gray => (c.fillSecondary, c.labelSecondary),
    };
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Icon(icon, size: 19, color: fg),
    );
  }
}

/// Selo de estado: "Pendente", "Prevista", "Não conta".
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.tone = Tone.gray});

  final String text;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg) = switch (tone) {
      Tone.accent => (c.accentFill, c.accent),
      Tone.warning => (c.warningFill, c.warning),
      Tone.negative => (c.negativeFill, c.negative),
      _ => (c.fillSecondary, c.labelSecondary),
    };
    return Container(
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Center(
        widthFactor: 1,
        child: Text(
          text,
          style: AppText.caption1.copyWith(color: fg, fontWeight: FontWeight.w600, height: 1.2),
        ),
      ),
    );
  }
}

/// Seta de "abre outra tela" no fim de uma linha.
class Chevron extends StatelessWidget {
  const Chevron({super.key});

  @override
  Widget build(BuildContext context) =>
      Icon(Icons.chevron_right_rounded, size: 22, color: context.colors.labelTertiary);
}

/// Linha com interruptor verde: o toque em qualquer ponto liga/desliga.
class ToggleRow extends StatelessWidget {
  const ToggleRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.tone = Tone.accent,
    this.error = false,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Tone tone;

  /// O subtítulo é uma mensagem de erro.
  final bool error;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onChanged != null;
    return InkWell(
      onTap: enabled ? () => onChanged!(!value) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          children: [
            if (icon != null) ...[IconTile(icon!, tone: tone), const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.body.copyWith(color: c.label)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: AppText.footnote.copyWith(color: error ? c.negative : c.labelSecondary)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            CupertinoSwitch(
              value: value,
              onChanged: onChanged,
              activeTrackColor: c.positiveFill,
              inactiveTrackColor: c.fill,
            ),
          ],
        ),
      ),
    );
  }
}

/// Controle segmentado em cápsula, com o marcador deslizando até a opção escolhida.
class Segmented extends StatelessWidget {
  const Segmented({super.key, required this.segments, required this.selected, required this.onChanged});

  final List<String> segments;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final n = segments.length;
    return Container(
      height: 36,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: c.fillSecondary, borderRadius: BorderRadius.circular(18)),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth / n;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                left: w * selected,
                top: 0,
                bottom: 0,
                width: w,
                child: Container(
                  decoration: BoxDecoration(
                    color: c.segmentSelected,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(color: Color(0x26000000), blurRadius: 8, offset: Offset(0, 3)),
                      BoxShadow(color: Color(0x0F000000), blurRadius: 1, offset: Offset(0, 3)),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (i, s) in segments.indexed)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == selected,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onChanged(i),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                s,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.footnote.copyWith(
                                  color: c.label,
                                  fontWeight: i == selected ? FontWeight.w600 : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Título grande de uma aba, com subtítulo (texto ou um controle).
class LargeTitle extends StatelessWidget {
  const LargeTitle(this.title, {super.key, this.subtitle});

  final String title;
  final Widget? subtitle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.largeTitle.copyWith(color: c.label)),
          if (subtitle != null)
            DefaultTextStyle.merge(
              style: AppText.subheadline.copyWith(color: c.labelSecondary),
              child: subtitle!,
            ),
        ],
      ),
    );
  }
}

/// Barra de abas flutuante, em vidro, sobre o conteúdo.
class GlassTabBar extends StatelessWidget {
  const GlassTabBar({super.key, required this.items, required this.selected, required this.onChanged});

  final List<(IconData, String)> items;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                boxShadow: [BoxShadow(color: c.glassShadow, blurRadius: 24, offset: const Offset(0, 8))],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: c.materialBar,
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(color: c.separator.withValues(alpha: 0.15), width: 0.5),
                    ),
                    child: Row(
                      children: [
                        for (final (i, (icon, label)) in items.indexed)
                          Expanded(child: _tab(c, icon, label, i == selected, () => onChanged(i))),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(AppColors c, IconData icon, String label, bool on, VoidCallback onTap) {
    final color = on ? c.accent : c.label;
    return Semantics(
      selected: on,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 52,
          decoration: BoxDecoration(
            color: on ? c.fillSecondary : const Color(0x00000000),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(height: 2),
              Text(
                label,
                style: AppText.caption2.copyWith(color: color, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Indicador de atividade (o "spinner" do iOS).
class Spinner extends StatelessWidget {
  const Spinner({super.key, this.radius = 10});

  final double radius;

  @override
  Widget build(BuildContext context) =>
      CupertinoActivityIndicator(radius: radius, color: context.colors.labelSecondary);
}

/// Faixa de aviso ou erro (amarela ou vermelha), de cantos arredondados.
class NoticeBanner extends StatelessWidget {
  const NoticeBanner({
    super.key,
    required this.negative,
    required this.icon,
    required this.title,
    required this.children,
  });

  final bool negative;
  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: negative ? c.negativeFill : c.warningFill,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 22, color: negative ? c.negative : c.warning),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title, style: AppText.headline.copyWith(color: c.label)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          DefaultTextStyle.merge(
            style: AppText.subheadline.copyWith(color: c.label),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
          ),
        ],
      ),
    );
  }
}

/// Alerta no estilo do iOS: título centrado, mensagem e dois botões lado a lado.
class AppAlert extends StatelessWidget {
  const AppAlert({super.key, required this.title, this.message, this.content, required this.actions});

  final String title;
  final String? message;
  final Widget? content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      title: Text(title, textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (message != null)
            Text(
              message!,
              textAlign: TextAlign.center,
              style: AppText.footnote.copyWith(color: c.labelSecondary),
            ),
          if (content != null) ...[const SizedBox(height: 12), content!],
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      actions: [
        Row(
          children: [
            for (final (i, a) in actions.indexed) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: a)],
          ],
        ),
      ],
    );
  }
}

/// Botão cinza (cancelar) para alertas e folhas.
ButtonStyle grayButton(BuildContext context) => TextButton.styleFrom(
  backgroundColor: context.colors.fillSecondary,
  foregroundColor: context.colors.accent,
  textStyle: AppText.headline,
  shape: const StadiumBorder(),
  minimumSize: const Size(64, 44),
);

/// Botão preenchido vermelho (apagar).
ButtonStyle destructiveButton(BuildContext context) => FilledButton.styleFrom(
  backgroundColor: context.colors.negative,
  foregroundColor: const Color(0xFFFFFFFF),
  textStyle: AppText.headline,
  shape: const StadiumBorder(),
  minimumSize: const Size(64, 44),
);
