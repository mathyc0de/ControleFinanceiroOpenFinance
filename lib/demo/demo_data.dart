/// Dados fictícios do modo demonstração: um banco com conta corrente e dois cartões,
/// com seis meses de gastos gerados a partir da data de hoje. Nomes de lojas e bancos
/// inventados; nenhum dado real.
library;

import 'package:http/testing.dart';

import '../domain/domain.dart';
import 'pluggy_fixtures.dart';

const demoItem = 'de000000-0000-4000-8000-0000000000a1';
const demoBankAccount = 'demo-conta';
const demoCard = 'demo-cartao';
const demoCard2 = 'demo-cartao-2';

/// Salário líquido da demonstração.
const double demoSalary = 8500;

/// Recorrentes da demonstração: (nome, valor, conta, texto que reconhece).
const demoRecurrings = <(String, double, String, String)>[
  ('Streaming Plus', 39.90, demoCard, 'streaming plus'),
  ('Condomínio', 650, demoBankAccount, 'condominio'),
  ('Academia Movimento', 99.90, demoCard2, 'academia movimento'),
];

/// Pluggy simulada com os dados da demonstração, relativos a `now`.
MockClient demoPluggy(DateTime Function() now) => MockClient((req) async {
  final data = DemoData(todayLocal(now()), now());
  final account = req.url.queryParameters['accountId'];
  return switch (req.url.path) {
    '/auth' => jsonResponse({'apiKey': 'demo'}),
    '/items/$demoItem' => jsonResponse({
      'id': demoItem,
      'status': 'UPDATED',
      'executionStatus': 'SUCCESS',
      'lastUpdatedAt': now().toUtc().subtract(const Duration(hours: 3)).toIso8601String(),
    }),
    '/accounts' => jsonResponse({
      'results': [
        {'id': demoBankAccount, 'name': 'Banco Exemplo - IP', 'type': 'BANK', 'balance': 4210.55},
        {'id': demoCard, 'name': 'Exemplo Platinum', 'type': 'CREDIT', 'balance': 1830.4},
        {'id': demoCard2, 'name': 'Modelo Gold', 'type': 'CREDIT', 'balance': 512.3},
      ],
    }),
    '/v2/transactions' => jsonResponse({'results': data.transactions[account] ?? const []}),
    '/bills' => jsonResponse({'results': data.bills[account] ?? const []}),
    _ => jsonResponse({'message': 'not found'}, 404),
  };
});

/// Gera as transações e faturas de seis meses até `today` ('YYYY-MM-DD').
class DemoData {
  DemoData(this.today, this.now) {
    _generate();
  }

  final String today;
  final DateTime now;
  final Map<String, List<Map<String, Object?>>> transactions = {demoBankAccount: [], demoCard: [], demoCard2: []};
  final Map<String, List<Map<String, Object?>>> bills = {demoCard: [], demoCard2: []};

  String _day(String month, int d) => '$month-${pad2(d.clamp(1, daysInMonth(month)))}';

  /// Variação pequena e repetível por mês (os gráficos não ficam retos).
  double _vary(double base, int i, int salt) => round2(base * (1 + 0.12 * (((i * 7 + salt * 3) % 9) - 4) / 4));

  void _generate() {
    final cur = monthOf(today);
    var n = 0;
    void bank(String date, double amount, String desc, String category) {
      if (date.compareTo(today) > 0) return;
      transactions[demoBankAccount]!.add(bankTx('b${n++}', date, amount, desc, category: category));
    }

    // cartão 1 fecha no dia 3 e vence no dia 10; cartão 2 fecha no dia 25 e vence no dia 5
    String billOf1(String date) {
      final m = monthOf(date);
      return int.parse(date.substring(8, 10)) >= 3 ? monthAdd(m, 1) : m;
    }

    String billOf2(String date) {
      final m = monthOf(date);
      return int.parse(date.substring(8, 10)) > 25 ? monthAdd(m, 2) : monthAdd(m, 1);
    }

    void card(String account, String date, double amount, String desc, String category) {
      if (date.compareTo(today) > 0) return;
      final bill = account == demoCard ? billOf1(date) : billOf2(date);
      transactions[account]!.add(cardTx('c${n++}', date, amount, bill, description: desc, category: category));
    }

    for (var i = 5; i >= 0; i--) {
      final m = monthAdd(cur, -i);
      bank(_day(m, 5), demoSalary, 'Salário Empresa Modelo', 'Salary');
      bank(_day(m, 6), -2200, 'Aluguel Apartamento', 'Rent');
      bank(_day(m, 8), -_vary(64, i, 1), 'Feira do Bairro', 'Groceries');
      bank(_day(m, 12), -119.90, 'Internet Fibra Rápida', 'Telecommunications');
      bank(_day(m, 14), -_vary(186, i, 2), 'Energia Elétrica', 'Electricity');
      bank(_day(m, 16), -_vary(28.5, i, 3), 'Padaria Pão Dourado', 'Food and drinks');
      bank(_day(m, 20), -650, 'Condomínio Residencial', 'Rent');
      bank(_day(m, 22), -180, 'Aulas de violão', 'Education');
      bank(_day(m, 27), -_vary(42, i, 4), 'Padaria Pão Dourado', 'Food and drinks');
      if (i % 2 == 0) bank(_day(m, 18), 640, 'Venda de bicicleta usada', 'Transfer - PIX');

      card(demoCard, _day(m, 4), _vary(412, i, 5), 'Supermercado Bom Preço', 'Groceries');
      card(demoCard, _day(m, 9), _vary(210, i, 6), 'Posto Avenida', 'Gas stations');
      card(demoCard, _day(m, 11), _vary(95, i, 7), 'Restaurante Sabor Caseiro', 'Eating out');
      card(demoCard, _day(m, 15), 39.90, 'Streaming Plus', 'Streaming');
      card(demoCard, _day(m, 17), _vary(34, i, 8), 'Transporte por app', 'Taxi and ride-hailing');
      card(demoCard, _day(m, 21), _vary(388, i, 9), 'Supermercado Bom Preço', 'Groceries');
      card(demoCard, _day(m, 24), _vary(58, i, 10), 'Farmácia Vida', 'Pharmacy');
      card(demoCard2, _day(m, 2), 99.90, 'Academia Movimento', 'Gyms and fitness centers');
      card(demoCard2, _day(m, 13), _vary(72, i, 11), 'Livraria Central', 'Education');
      if (i % 2 == 1) card(demoCard2, _day(m, 19), _vary(189, i, 12), 'Loja Estilo', 'Clothing');
    }

    // um notebook em 10 parcelas, comprado há dois meses: o banco manda todas
    final buy = _day(monthAdd(cur, -2), 20);
    final firstBill = billOf1(buy);
    for (var k = 1; k <= 10; k++) {
      final date = _day(monthAdd(monthOf(buy), k - 1), 20);
      transactions[demoCard]!.add(
        cardTx(
          'nb$k',
          date,
          450,
          monthAdd(firstBill, k - 1),
          inst: k,
          total: 10,
          pd: '${buy}T15:00:00.000Z',
          description: 'Loja Tech Notebook $k/10',
          category: 'Electronics',
          status: date.compareTo(today) > 0 ? 'PENDING' : null,
        ),
      );
    }

    // faturas fechadas: o total é a soma do que foi lançado em cada uma
    for (final (account, closeDay, dueDay, dueOffset) in [(demoCard, 3, 10, 0), (demoCard2, 25, 5, 1)]) {
      for (var i = 5; i >= 0; i--) {
        final dueMonth = monthAdd(cur, -i);
        final closing = _day(monthAdd(dueMonth, -dueOffset), closeDay);
        if (closing.compareTo(today) > 0) continue;
        final total = sumOf(
          transactions[account]!.where(
            (t) => (t['creditCardMetadata']! as Map<String, Object?>)['billForecastDate'] == dueMonth,
          ),
          (t) => (t['amount']! as num).toDouble(),
        );
        if (total == 0) continue;
        bills[account]!.add(bill('f-$account-$dueMonth', _day(dueMonth, dueDay), closing, round2(total)));
      }
    }
  }
}
