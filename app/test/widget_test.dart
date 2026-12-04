import 'package:controle_financeiro/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('abre o app', (tester) async {
    await tester.pumpWidget(const ControleFinanceiroApp());
    expect(find.text('Controle Financeiro'), findsOneWidget);
  });
}
