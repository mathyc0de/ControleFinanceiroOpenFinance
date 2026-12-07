/// Tema do Material montado a partir dos tokens, no modo claro e no escuro.
library;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'tokens.dart';
import 'typography.dart';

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
  const capsule = WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder());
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
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpace.lg)),
    iconSize: const WidgetStatePropertyAll(18),
    textStyle: WidgetStatePropertyAll(text ?? AppText.subheadline.copyWith(fontWeight: FontWeight.w600)),
    splashFactory: NoSplash.splashFactory,
  );
  // borda "underline" sem traço: o rótulo fica dentro do campo preenchido, não sobre a borda
  final fieldBorder = UnderlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.md),
    borderSide: BorderSide.none,
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: appFont,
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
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
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpace.sm)),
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
      titleTextStyle: on(AppText.headline, c.label),
      contentTextStyle: on(AppText.footnote, c.labelSecondary),
      actionsPadding: const EdgeInsets.fromLTRB(AppSpace.xl, 0, AppSpace.xl, AppSpace.xl),
      insetPadding: const EdgeInsets.symmetric(horizontal: AppSpace.xxxl + AppSpace.xs, vertical: AppSpace.xxl),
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
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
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
      contentPadding: const EdgeInsets.fromLTRB(AppSpace.md, AppSpace.sm, AppSpace.md, AppSpace.sm + AppSpace.xxs),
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
      // o fundo do aviso é escuro nos dois temas: o destaque claro tem contraste
      actionTextColor: AppColors.dark.accent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
      elevation: 0,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.bgElevated,
      surfaceTintColor: const Color(0x00000000),
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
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
      decoration: BoxDecoration(
        color: c.label.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      textStyle: AppText.footnote.copyWith(color: c.bgElevated),
    ),
  );
}
