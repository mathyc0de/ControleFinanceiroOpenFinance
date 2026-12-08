/// Ícones, selos e setas que marcam o estado de uma linha.
library;

import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';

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
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.sm)),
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
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.capsule)),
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
