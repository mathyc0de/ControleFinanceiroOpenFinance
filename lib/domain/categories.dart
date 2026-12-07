/// Categorias da Pluggy: o que é movimentação interna e a tradução para português.
library;

/// Categorias da Pluggy que não são gasto (contá-las duplicaria a fatura do cartão).
const List<String> internalCategories = [
  'Credit card payment', 'Same person transfer', 'Transfer - Internal', //
  'Investments', 'Proceeds interests and dividends', 'Fixed income',
];

/// Descrições que indicam movimentação interna mesmo sem a categoria certa.
const List<String> internalPrefixes = ['Pagamento de fatura', 'Pagamento recebido', 'Aplicação', 'Resgate'];

const String noCategoryPt = 'Sem categoria';

const Map<String, String> categoryNamesPt = {
  'Groceries': 'Supermercado', 'Eating out': 'Restaurantes', 'Food and drinks': 'Alimentação', //
  'Services': 'Serviços', 'Gas stations': 'Combustível', 'Vehicle maintenance': 'Manutenção do carro',
  'Shopping': 'Compras', 'Online shopping': 'Compras online', 'Leisure': 'Lazer',
  'Tax on financial operations': 'IOF', 'Transfers': 'Transferências',
  'Transfer - PIX': 'Pix', 'Electronics': 'Eletrônicos', 'Clothing': 'Roupas',
  'Wellness and fitness': 'Bem-estar', 'Gyms and fitness centers': 'Academia',
  'Digital services': 'Serviços digitais', 'Pharmacy': 'Farmácia',
  'Interests charged': 'Juros', 'Late payment and overdraft costs': 'Multas e atraso',
  'Houseware': 'Casa', 'Telecommunications': 'Telecom', 'Mobile': 'Celular',
  'Bank fees': 'Tarifas bancárias', 'Pet supplies and vet': 'Pet',
  'Taxi and ride-hailing': 'Transporte por app', 'Parking': 'Estacionamento',
  'Loans and financing': 'Empréstimos', 'Electricity': 'Energia', 'Travel': 'Viagem',
  'Gambling': 'Apostas', 'Automotive': 'Automotivo', 'Cashback': 'Cashback',
  'Health': 'Saúde', 'Education': 'Educação', 'Rent': 'Aluguel', 'Water': 'Água',
  'Streaming': 'Streaming', 'Insurance': 'Seguros', 'Salary': 'Salário',
  'Same person transfer': 'Transferência entre contas suas',
  'Credit card payment': 'Pagamento de fatura', 'Investments': 'Investimentos',
  'Transfer - Internal': 'Transferência interna',
};

String categoryPt(String? category) {
  if (category == null || category.isEmpty) return noCategoryPt;
  return categoryNamesPt[category] ?? category;
}
