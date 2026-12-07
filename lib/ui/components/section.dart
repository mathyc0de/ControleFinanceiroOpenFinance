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
