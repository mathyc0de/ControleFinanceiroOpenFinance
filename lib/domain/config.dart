/// Validação da configuração informada pelo usuário.
library;

final RegExp _uuid = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$', caseSensitive: false);

/// Aceita itemId separados por vírgula, espaço, ponto e vírgula ou quebra de linha (sem repetidos).
List<String> parseItemIds(String? text) {
  final seen = <String>{};
  return [
    for (final s in (text ?? '').split(RegExp(r'[\s,;]+')))
      if (s.trim().isNotEmpty && seen.add(s.trim())) s.trim(),
  ];
}

List<String> invalidItemIds(List<String> ids) => ids.where((id) => !_uuid.hasMatch(id)).toList();
