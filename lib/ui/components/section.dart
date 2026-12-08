/// Seção agrupada no estilo do iOS e suas linhas.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';

/// Seção agrupada: cabeçalho (título, total à direita e uma nota abaixo, todos
/// opcionais, sempre no mesmo estilo), um bloco de cantos arredondados com as linhas
/// separadas por filetes, e rodapé opcional.
class Section extends StatelessWidget {
  const Section({
    super.key,
    this.header,
    this.total,
    this.totalKey,
    this.note,
    this.footer,
    this.padded = false,
    this.separated = true,
    required this.children,
  });

  final String? header;

  /// Total da seção, alinhado à direita do título.
  final String? total;
  final Key? totalKey;

  /// Linha menor sob o título (ex.: "3 itens · vence em dez/2026").
  final String? note;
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
    final titleStyle = AppText.headline.copyWith(color: c.label);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.xs, 0, AppSpace.xs, AppSpace.sm),
              child: Semantics(
                header: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (total == null)
                      Text(header!, style: titleStyle)
                    else
                      LabelValue(
                        labelText: header!,
                        labelStyle: titleStyle,
                        label: Text(header!, style: titleStyle),
                        value: Text(
                          total!,
                          key: totalKey,
                          style: titleStyle.copyWith(fontFeatures: tabular),
                        ),
                      ),
                    if (note != null && note!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpace.xxs),
                        child: Text(note!, style: AppText.footnote.copyWith(color: c.labelSecondary)),
                      ),
                  ],
                ),
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(color: c.bgElevated, borderRadius: BorderRadius.circular(AppRadius.lg)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: Material(
                type: MaterialType.transparency,
                child: Padding(
                  padding: padded ? const EdgeInsets.all(AppSpace.lg) : EdgeInsets.zero,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
                ),
              ),
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.sm, AppSpace.lg, 0),
              child: Text(footer!, style: AppText.footnote.copyWith(color: c.labelSecondary)),
            ),
        ],
      ),
    );
  }
}

/// Linha de lista vazia ("Nenhuma compra nesta fatura."), no mesmo tom em todas as telas.
class EmptyRow extends StatelessWidget {
  const EmptyRow(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.md),
    child: Text(text, style: AppText.body.copyWith(color: context.colors.labelSecondary)),
  );
}

/// O número principal de uma tela ("Resta no mês", total da fatura): rótulo, valor
/// grande, uma linha de contexto e, opcional, uma barra fina de quanto já foi usado.
class HeroAmount extends StatelessWidget {
  const HeroAmount({
    super.key,
    required this.label,
    required this.amount,
    this.amountKey,
    this.negative = false,
    this.caption,
    this.progress,
    this.progressLabel,
    this.action,
  });

  final String label;
  final String amount;
  final Key? amountKey;

  /// Botão ao lado do rótulo (ex.: alterar o salário).
  final Widget? action;

  /// O valor em vermelho (ex.: gastou mais que o salário).
  final bool negative;
  final String? caption;

  /// Fração usada (0 a 1; acima de 1 a barra fica cheia e vermelha).
  final double? progress;

  /// O que a barra mostra, para o leitor de tela.
  final String? progressLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final p = progress;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.xl, AppSpace.lg, AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppText.subheadline.copyWith(color: c.labelSecondary, fontWeight: FontWeight.w600),
                ),
              ),
              ?action,
            ],
          ),
          const SizedBox(height: AppSpace.xxs),
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.5,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                amount,
                key: amountKey,
                style: AppText.amountHero.copyWith(color: negative ? c.negative : c.label),
              ),
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: AppSpace.xxs),
            Text(
              caption!,
              style: AppText.subheadline.copyWith(color: c.labelSecondary, fontFeatures: tabular),
            ),
          ],
          if (p != null) ...[
            const SizedBox(height: AppSpace.md),
            Semantics(
              label: progressLabel,
              value: '${(p * 100).round()}%',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.bar),
                child: SizedBox(
                  height: 6,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: c.fill),
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: p.clamp(0, 1).toDouble(),
                        child: ColoredBox(color: p > 1 ? c.negative : c.accent),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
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

/// Rótulo e valor lado a lado; sem largura para os dois (tela estreita, fonte grande),
/// o valor desce para baixo do rótulo, em vez de o rótulo quebrar letra a letra.
class LabelValue extends StatelessWidget {
  const LabelValue({
    super.key,
    required this.label,
    required this.labelText,
    required this.labelStyle,
    required this.value,
  });

  /// O rótulo como aparece (pode ter notas abaixo).
  final Widget label;

  /// O texto principal do rótulo e o estilo dele, para medir a maior palavra.
  final String labelText;
  final TextStyle labelStyle;
  final Text value;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scaler = MediaQuery.textScalerOf(context);
      final base = DefaultTextStyle.of(context).style;
      final valueWidth = _textWidth(value.data ?? '', base.merge(value.style), scaler);
      final longestWord = labelText
          .split(' ')
          .fold<double>(0, (m, w) => math.max(m, _textWidth(w, base.merge(labelStyle), scaler)));
      if (box.maxWidth - valueWidth - AppSpace.md >= longestWord) {
        return Row(
          children: [
            Expanded(child: label),
            const SizedBox(width: AppSpace.md),
            value,
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label,
          const SizedBox(height: AppSpace.xs),
          value,
        ],
      );
    },
  );

  static double _textWidth(String text, TextStyle style, TextScaler scaler) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }
}

/// Linha "rótulo ........ valor" dentro de uma seção, com ação opcional à direita.
class AmountRow extends StatelessWidget {
  const AmountRow({
    super.key,
    required this.label,
    required this.value,
    this.trailing,
    this.valueKey,
    this.bold = false,
    this.note,
  });

  final String label;
  final String value;
  final Widget? trailing;
  final Key? valueKey;
  final bool bold;

  /// Texto menor abaixo do rótulo (ex.: de onde vem a estimativa).
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final weight = bold ? FontWeight.w600 : FontWeight.w400;
    final labelStyle = AppText.body.copyWith(color: c.label, fontWeight: weight);
    return Padding(
      padding: trailing != null
          ? const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.xs, AppSpace.xs, AppSpace.xs)
          : const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.row),
      child: Row(
        children: [
          Expanded(
            child: LabelValue(
              labelText: label,
              labelStyle: labelStyle,
              label: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: labelStyle),
                  if (note != null && note!.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.xxs),
                    Text(note!, style: AppText.footnote.copyWith(color: c.labelSecondary)),
                  ],
                ],
              ),
              value: Text(
                value,
                key: valueKey,
                style: AppText.body.copyWith(color: c.label, fontWeight: weight, fontFeatures: tabular),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Linha de lista com valor: ícone opcional, título, subtítulo e o valor à direita (ou
/// abaixo, sem largura). Tocável quando há `onTap` (alvo de 48 dp).
class AmountTile extends StatelessWidget {
  const AmountTile({
    super.key,
    this.leading,
    required this.title,
    this.titleStyle,
    this.subtitle,
    required this.amount,
    this.amountKey,
    this.amountStyle,
    this.trailing,
    this.onTap,
  });

  final Widget? leading;
  final String title;
  final TextStyle? titleStyle;
  final Widget? subtitle;
  final String amount;
  final Key? amountKey;
  final TextStyle? amountStyle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tStyle = AppText.body.copyWith(color: c.label).merge(titleStyle);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: onTap == null ? 44 : minTapTarget),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpace.lg,
            AppSpace.row,
            trailing == null ? AppSpace.lg : AppSpace.sm,
            AppSpace.row,
          ),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: AppSpace.md)],
              Expanded(
                child: LabelValue(
                  labelText: title,
                  labelStyle: tStyle,
                  label: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: tStyle),
                      if (subtitle != null)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpace.xxs),
                          child: DefaultTextStyle.merge(
                            style: AppText.subheadline.copyWith(color: c.labelSecondary),
                            child: subtitle!,
                          ),
                        ),
                    ],
                  ),
                  value: Text(
                    amount,
                    key: amountKey,
                    style: AppText.body.copyWith(color: c.label, fontFeatures: tabular).merge(amountStyle),
                  ),
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: AppSpace.xs), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}
