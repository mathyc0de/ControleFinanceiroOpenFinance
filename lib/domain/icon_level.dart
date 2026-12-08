/// Nível do ícone do app: o "anel do mês" mostra quanto do salário ainda resta.
library;

/// Níveis desenhados (em % do anel), do maior para o menor. O de 75% é o ícone principal.
const iconLevels = [100, 75, 50, 25];

/// O nível do ícone de instalação, usado enquanto o app não sabe quanto resta.
const defaultIconLevel = 75;

/// Tolerância, em pontos percentuais: um nível vale a partir de 5 pontos abaixo dele.
const iconLevelTolerance = 5;

/// Nível do anel para o que resta do salário no mês.
///
/// É o maior nível que a fração restante alcança, com 5 pontos de tolerância: de 95% para
/// cima é 100; de 70%, 75; de 45%, 50; abaixo disso (inclusive no negativo), 25. Sem
/// salário informado não há fração, e o resultado é null (o ícone fica como está).
int? iconLevelFor({required double remaining, required double salary}) {
  if (salary <= 0) return null;
  final pct = remaining / salary * 100;
  for (final level in iconLevels) {
    if (pct >= level - iconLevelTolerance) return level;
  }
  return iconLevels.last;
}
