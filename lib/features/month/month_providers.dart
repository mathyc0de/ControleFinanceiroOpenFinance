/// Estado da aba "Mês atual": o salário e a previsão do mês.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/domain.dart';
import '../transactions/ledger_providers.dart';

/// Salário líquido mensal (null: ainda não informado).
final salaryProvider = AsyncNotifierProvider<SalaryNotifier, double?>(SalaryNotifier.new);

class SalaryNotifier extends AsyncNotifier<double?> {
  @override
  Future<double?> build() => ref.watch(databaseProvider).salary();

  Future<void> save(double? value) async {
    await ref.read(databaseProvider).setSalary(value);
    state = AsyncData(value);
  }
}

/// "Mês atual": quanto sai no mês e quanto resta do salário (null: sem transações).
final currentMonthProvider = FutureProvider<MonthForecast?>((ref) async {
  final data = await ref.watch(localDataProvider.future);
  final salary = await ref.watch(salaryProvider.future);
  if (data.txs.isEmpty) return null;
  final today = ref.watch(todayProvider);
  return forecastMonth(
    data.withProjected(today),
    data.bills,
    monthOf(today),
    today,
    salary ?? 0,
    recurrings: data.recurrings,
  );
});
