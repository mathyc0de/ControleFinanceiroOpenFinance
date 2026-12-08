/// Moldura das telas: título grande, barra de abas, indicador de atividade e avisos.
library;

import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';

/// Título grande de uma aba, com subtítulo (texto ou um controle).
class LargeTitle extends StatelessWidget {
  const LargeTitle(this.title, {super.key, this.subtitle});

  final String title;
  final Widget? subtitle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.xxs, bottom: AppSpace.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // fonte do sistema bem grande: o título cresce até 1,5x, para não ocupar a tela
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.5,
            child: Text(title, style: AppText.largeTitle.copyWith(color: c.label)),
          ),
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

/// Botão redondo do topo da tela (ex.: "Ajustes", "Nova recorrente"): 36 dp de
/// desenho e 48 dp de alvo de toque.
class AppBarAction extends StatelessWidget {
  const AppBarAction({super.key, required this.tooltip, required this.icon, required this.onPressed});

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    icon: Icon(icon, size: 20),
    style: IconButton.styleFrom(
      backgroundColor: context.colors.fillSecondary,
      fixedSize: const Size(36, 36),
      minimumSize: const Size(36, 36),
      tapTargetSize: MaterialTapTargetSize.padded,
    ),
    onPressed: onPressed,
  );
}

/// Barra de abas flutuante, em vidro, sobre o conteúdo. A fonte do sistema cresce até
/// 1,3x aqui (a barra fica sempre à vista); a altura acompanha.
class GlassTabBar extends StatelessWidget {
  const GlassTabBar({super.key, required this.items, required this.selected, required this.onChanged});

  final List<(IconData, String)> items;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: _bar(c));
  }

  Widget _bar(AppColors c) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: AppSpace.sm),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.sm, AppSpace.lg, AppSpace.sm),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.capsule),
                boxShadow: [BoxShadow(color: c.glassShadow, blurRadius: 24, offset: const Offset(0, 8))],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.capsule),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpace.xs),
                    decoration: BoxDecoration(
                      color: c.materialBar,
                      borderRadius: BorderRadius.circular(AppRadius.capsule),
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
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs, vertical: AppSpace.xs),
          decoration: BoxDecoration(
            color: on ? c.fillSecondary : const Color(0x00000000),
            borderRadius: BorderRadius.circular(AppRadius.capsule),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(height: AppSpace.xxs),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption1.copyWith(color: color, fontWeight: FontWeight.w600),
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
      margin: const EdgeInsets.only(top: AppSpace.sm, bottom: AppSpace.xs),
      padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.lg, AppSpace.lg, AppSpace.sm),
      decoration: BoxDecoration(
        color: negative ? c.negativeFill : c.warningFill,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 22, color: negative ? c.negative : c.warning),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(title, style: AppText.headline.copyWith(color: c.label)),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          DefaultTextStyle.merge(
            style: AppText.subheadline.copyWith(color: c.label),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
          ),
        ],
      ),
    );
  }
}
