/// Controles: interruptor numa linha e controle segmentado.
library;

import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSwitch;
import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'badges.dart';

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
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.row),
        child: Row(
          children: [
            if (icon != null) ...[IconTile(icon!, tone: tone), const SizedBox(width: AppSpace.md)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.body.copyWith(color: c.label)),
                  if (subtitle != null) ...[
                    const SizedBox(height: AppSpace.xxs),
                    Text(subtitle!, style: AppText.footnote.copyWith(color: error ? c.negative : c.labelSecondary)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpace.md),
            CupertinoSwitch(value: value, onChanged: onChanged, activeTrackColor: c.accent, inactiveTrackColor: c.fill),
          ],
        ),
      ),
    );
  }
}

/// Controle segmentado em cápsula, com o marcador deslizando até a opção escolhida.
/// Pelo menos 48 dp de altura (alvo de toque), mais com a fonte do sistema grande.
class Segmented extends StatelessWidget {
  const Segmented({super.key, required this.segments, required this.selected, required this.onChanged});

  final List<String> segments;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final n = segments.length;
    final height = math.max(minTapTarget, MediaQuery.textScalerOf(context).scale(18) + 24);
    return Container(
      height: height,
      padding: const EdgeInsets.all(AppSpace.xxs),
      decoration: BoxDecoration(color: c.fillSecondary, borderRadius: BorderRadius.circular(height / 2)),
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
                    borderRadius: BorderRadius.circular(height / 2 - AppSpace.xxs),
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
                              padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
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
