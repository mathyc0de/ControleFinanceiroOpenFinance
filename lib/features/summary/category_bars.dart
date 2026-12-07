import 'package:material_ui/material_ui.dart';

import '../../domain/domain.dart';
import '../../ui/design.dart';

/// "+R$ 10,00", "-R$ 5,00" ou "igual".
String _change(double c) => c > 0
    ? '+${brl(c)}'
    : c < 0
    ? brl(c)
    : 'igual';

/// Barras horizontais ordenadas (maior primeiro), uma cor só; abaixo de cada uma, o mês
/// anterior e a variação em texto. As categorias sem gasto no mês (só no anterior)
/// ficam numa lista recolhida.
class CategoryBars extends StatelessWidget {
  const CategoryBars(this.all, {super.key});

  final List<CategoryRow> all;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final c = context.colors;
    final rows = all.where((r) => r.current.abs() > 0.005).toList();
    final onlyPrevious = all.where((r) => r.current.abs() <= 0.005).toList();
    final maxValue = rows.fold<double>(0, (m, r) => r.current > m ? r.current : m);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (rows.isEmpty) Text('Nenhum gasto neste mês.', style: AppText.body.copyWith(color: c.labelSecondary)),
        for (final (i, r) in rows.indexed)
          Padding(
            key: Key('cat-${r.category}'),
            padding: EdgeInsets.only(top: i == 0 ? 0 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LabelValue(
                  labelText: r.category,
                  labelStyle: AppText.body.copyWith(color: c.label),
                  label: Text(r.category, style: AppText.body.copyWith(color: c.label)),
                  value: Text(
                    brl(r.current),
                    style: AppText.body.copyWith(color: c.label, fontWeight: FontWeight.w600, fontFeatures: tabular),
                  ),
                ),
                const SizedBox(height: 6),
                LayoutBuilder(
                  builder: (_, box) {
                    final frac = maxValue > 0 && r.current > 0 ? r.current / maxValue : 0.0;
                    return Stack(
                      children: [
                        Container(
                          height: 8,
                          decoration: BoxDecoration(color: c.fill, borderRadius: BorderRadius.circular(4)),
                        ),
                        Container(
                          width: box.maxWidth * frac,
                          height: 8,
                          decoration: BoxDecoration(color: c.chartSpent, borderRadius: BorderRadius.circular(4)),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 4),
                Text(
                  'mês anterior ${brl(r.previous)} · ${_change(r.change)}',
                  style: text.bodySmall?.copyWith(fontFeatures: tabular),
                ),
              ],
            ),
          ),
        if (onlyPrevious.isNotEmpty)
          ExpansionTile(
            key: const Key('onlyPrevious'),
            tilePadding: EdgeInsets.zero,
            title: Text(
              '${plural(onlyPrevious.length, 'categoria', 'categorias')} '
              'só no mês anterior',
              style: text.bodyMedium?.copyWith(color: c.labelSecondary),
            ),
            children: [
              for (final r in onlyPrevious)
                ListTile(
                  key: Key('cat-${r.category}'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(r.category),
                  trailing: Text('mês anterior ${brl(r.previous)}', style: text.bodySmall),
                ),
            ],
          ),
      ],
    );
  }
}
