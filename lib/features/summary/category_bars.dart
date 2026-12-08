import 'package:material_ui/material_ui.dart';

import '../../domain/domain.dart';
import '../../ui/design.dart';

/// Barras horizontais ordenadas (maior primeiro), uma cor só, com o valor de cada
/// categoria. As que só tiveram gasto no mês anterior ficam de fora.
class CategoryBars extends StatelessWidget {
  const CategoryBars(this.all, {super.key});

  final List<CategoryRow> all;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rows = all.where((r) => r.current.abs() > 0.005).toList();
    final maxValue = rows.fold<double>(0, (m, r) => r.current > m ? r.current : m);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (rows.isEmpty) Text('Nenhum gasto neste mês.', style: AppText.body.copyWith(color: c.labelSecondary)),
        for (final (i, r) in rows.indexed)
          Padding(
            key: Key('cat-${r.category}'),
            padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpace.lg),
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
                const SizedBox(height: AppSpace.sm),
                LayoutBuilder(
                  builder: (_, box) {
                    final frac = maxValue > 0 && r.current > 0 ? r.current / maxValue : 0.0;
                    return Stack(
                      children: [
                        Container(
                          height: 8,
                          decoration: BoxDecoration(color: c.fill, borderRadius: BorderRadius.circular(AppRadius.bar)),
                        ),
                        Container(
                          width: box.maxWidth * frac,
                          height: 8,
                          decoration: BoxDecoration(
                            color: c.chartSpent,
                            borderRadius: BorderRadius.circular(AppRadius.bar),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }
}
