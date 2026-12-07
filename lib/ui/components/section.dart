/// Seção agrupada no estilo do iOS e suas linhas.
library;

import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/typography.dart';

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
    return Padding(
      padding: EdgeInsets.fromLTRB(16, trailing == null ? 11 : 4, trailing == null ? 16 : 4, trailing == null ? 11 : 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppText.body.copyWith(color: c.label, fontWeight: weight),
                ),
                if (note != null && note!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(note!, style: AppText.footnote.copyWith(color: c.labelSecondary)),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            key: valueKey,
            style: AppText.body.copyWith(color: c.label, fontWeight: weight, fontFeatures: tabular),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
