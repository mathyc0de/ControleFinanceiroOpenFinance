import 'package:material_ui/material_ui.dart';

import '../../domain/domain.dart';
import '../../ui/design.dart';

/// Um número em destaque do Resumo (o primeiro, maior e com o rótulo na cor do app).
class KpiCard extends StatelessWidget {
  const KpiCard(this.label, this.value, {super.key, required this.valueKey, this.lead = false});

  final Key valueKey;
  final String label;
  final double value;
  final bool lead;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.md, AppSpace.lg, AppSpace.lg),
      decoration: BoxDecoration(color: c.bgElevated, borderRadius: BorderRadius.circular(AppRadius.lg)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppText.caption1.copyWith(color: lead ? c.accent : c.labelSecondary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpace.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              brl(value),
              key: valueKey,
              style: (lead ? AppText.largeTitle : AppText.title2).copyWith(
                color: c.label,
                fontWeight: FontWeight.w700,
                fontFeatures: tabular,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
