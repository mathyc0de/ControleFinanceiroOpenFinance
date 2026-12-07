/// Avisos de sync: bancos sem dados, consentimento vencido, cartões sem lançamentos.
library;

import 'dates.dart';
import 'labels.dart';
import 'models.dart';
import 'money.dart';

/// Dias sem atualização no Meu Pluggy a partir dos quais o banco é dado como parado.
const int itemStaleDays = 3;

/// Problemas de um item que deixariam o banco sem dados (ou com dados velhos) sem
/// nenhum erro de HTTP: status ruim, última atualização falhou, nenhuma conta
/// compartilhada, consentimento vencido, dados parados há dias.
List<String> itemWarnings(PluggyItem item, int accountCount, DateTime now) {
  final out = <String>[];
  final status = item.status;
  // só a mensagem do banco, que é para pessoas; códigos (ERROR, LOGIN_ERROR) não
  final detailText = item.errorMessage.isNotEmpty ? ' (${item.errorMessage})' : '';
  if (status == 'OUTDATED') {
    out.add('a última atualização no Meu Pluggy falhou$detailText; os dados podem estar desatualizados');
  } else if (status.isNotEmpty && status != 'UPDATED' && status != 'UPDATING') {
    out.add(
      '${itemStatusLabel(status).toLowerCase()} no Meu Pluggy$detailText; pode ser preciso renovar o consentimento',
    );
  }
  final consent = DateTime.tryParse(item.consentExpiresAt);
  if (consent != null && consent.isBefore(now)) {
    out.add('o consentimento venceu em ${brDay(item.consentExpiresAt)}; renove no Meu Pluggy');
  }
  if (accountCount == 0) {
    out.add('nenhuma conta compartilhada; confira no Meu Pluggy se o banco está conectado e autorizado');
  }
  final updated = DateTime.tryParse(item.lastUpdatedAt);
  if (updated != null && status == 'UPDATED') {
    final days = now.difference(updated).inMilliseconds / Duration.millisecondsPerDay;
    if (days > itemStaleDays) {
      out.add('sem atualização no Meu Pluggy desde ${brDay(item.lastUpdatedAt)}');
    }
  }
  return out;
}

/// Cartão com limite usado e nenhuma transação: a instituição não está repassando os
/// lançamentos pelo Open Finance.
List<String> accountWarnings(Account a, int txCount) {
  if (a.isCard && txCount == 0 && a.balance > 0) {
    return [
      'o banco informa ${brl(a.balance)} de limite usado, mas não enviou nenhuma compra '
          'pelo Open Finance; os itens deste cartão não aparecem nas faturas',
    ];
  }
  return const [];
}
