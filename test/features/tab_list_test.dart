// Conteúdo das abas enquanto recarregam.
import 'dart:async';

import 'package:controle_financeiro/features/home/tab_list.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Source extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

void main() {
  test('shownValue: ao recarregar mostra o valor anterior; com erro, nada', () async {
    var gate = Completer<int>();
    final source = NotifierProvider<_Source, int>(_Source.new);
    final derived = FutureProvider<int>((ref) {
      ref.watch(source);
      return gate.future;
    });
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.listen(derived, (_, _) {});
    gate.complete(1);
    await c.read(derived.future);
    expect(shownValue(c.read(derived)), 1);

    gate = Completer<int>();
    c.read(source.notifier).bump(); // dependência mudou: recalcula
    final reloading = c.read(derived);
    expect(reloading.isLoading, isTrue);
    expect(shownValue(reloading), 1);

    final failing = FutureProvider<int>((ref) async => throw StateError('falhou'));
    c.listen(failing, (_, _) {});
    await c.read(failing.future).then((_) {}, onError: (_) {});
    expect(c.read(failing).hasError, isTrue);
    expect(shownValue(c.read(failing)), isNull);
  });
}
