/// Avisos de sync: bancos sem dados, consentimento vencido, cartões sem lançamentos.
library;

import 'models.dart';
import 'money.dart';

/// Dias sem atualização no Meu Pluggy a partir dos quais o banco é dado como parado.
const int itemStaleDays = 3;

/// Nome do banco para avisos: o da conta corrente (o do cartão costuma ser o produto,
/// ex. "Platinum"), senão o de qualquer conta, senão o do conector, senão o início do itemId.
String bankLabel(String itemId, PluggyItem? item, List<Account> accounts) {
  final named = accounts.where((a) => a.name.isNotEmpty).toList();
  final bank = named.where((a) => a.type == accountTypeBank);
  final acc = bank.isNotEmpty ? bank.first : (named.isNotEmpty ? named.first : null);
  if (acc != null) return acc.name.split(' - ').first.trim();
  final conn = item?.connectorName ?? '';
  if (conn.isNotEmpty && conn != 'MeuPluggy') return conn;
  return 'Banco ${itemId.length > 8 ? itemId.substring(0, 8) : itemId}…';
}

String _day(String iso) => iso.length >= 10 ? iso.substring(0, 10) : iso;

/// Problemas de um item que deixariam o banco sem dados (ou com dados velhos) sem
/// nenhum erro de HTTP: status ruim, última atualização falhou, nenhuma conta
/// compartilhada, consentimento vencido, dados parados há dias.
List<String> itemWarnings(PluggyItem item, int accountCount, DateTime now) {
  final out = <String>[];
  final status = item.status;
  final detail = item.errorMessage.isNotEmpty
      ? item.errorMessage
      : (item.errorCode.isNotEmpty ? item.errorCode : item.executionStatus);
  final detailText = detail.isNotEmpty ? ' ($detail)' : '';
  if (status == 'OUTDATED') {
    out.add('a última atualização no Meu Pluggy falhou$detailText; os dados podem estar desatualizados');
  } else if (status.isNotEmpty && status != 'UPDATED' && status != 'UPDATING') {
    out.add('está com status $status$detailText no Meu Pluggy (pode precisar renovar o consentimento)');
  }
  final consent = DateTime.tryParse(item.consentExpiresAt);
  if (consent != null && consent.isBefore(now)) {
    out.add('o consentimento venceu em ${_day(item.consentExpiresAt)}; renove no Meu Pluggy');
  }
  if (accountCount == 0) {
    out.add('nenhuma conta compartilhada; confira no Meu Pluggy se o banco está conectado e autorizado');
  }
  final updated = DateTime.tryParse(item.lastUpdatedAt);
  if (updated != null && status == 'UPDATED') {
    final days = now.difference(updated).inMilliseconds / Duration.millisecondsPerDay;
    if (days > itemStaleDays) {
      out.add('sem atualização no Meu Pluggy desde ${_day(item.lastUpdatedAt)}');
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
