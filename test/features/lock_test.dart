// Bloqueio com biometria/PIN simulados.

import 'package:controle_financeiro/data/credentials.dart';
import 'package:controle_financeiro/data/db.dart';
import 'package:controle_financeiro/data/device_auth.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/memory_credentials_store.dart';
import '../helpers/pluggy_fake.dart';
import '../helpers/test_app.dart';

void main() {
  Future<void> background(WidgetTester tester) async {
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
  }

  Future<void> foreground(WidgetTester tester) async {
    for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
  }

  testWidgets('bloqueio: liga nas configurações, trava ao ir para o segundo plano e destrava', (tester) async {
    tallScreen(tester);
    final auth = FakeAuth();
    final db = AppDatabase(NativeDatabase.memory());
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store, db: db, auth: auth));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lockScreen')), findsNothing); // desligado por padrão
    await background(tester);
    await foreground(tester);
    expect(find.byKey(const Key('lockScreen')), findsNothing);
    expect(auth.calls, 0);

    await tester.tap(find.byTooltip('Configurar Pluggy'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lockSwitch')));
    await tester.pumpAndSettle();
    expect(auth.calls, 1); // confirma antes de ligar
    expect(await db.lockEnabled(), isTrue);

    // inativo (seletor de apps): cobre o conteúdo, sem pedir nada se voltar direto
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.byKey(const Key('privacyCover')), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('privacyCover')), findsNothing);
    expect(auth.calls, 1);

    await background(tester);
    auth.result = false; // na volta, cancelou: continua travado
    await foreground(tester);
    expect(auth.calls, 2);
    expect(find.byKey(const Key('lockScreen')), findsOneWidget);
    expect(find.text('Configurar Pluggy'), findsNothing); // a tela de baixo some

    auth.result = true;
    await tester.tap(find.text('Desbloquear'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lockScreen')), findsNothing);
    expect(find.text('Configurar Pluggy'), findsOneWidget); // volta para onde estava

    // desligar não pede autenticação
    await tester.tap(find.byKey(const Key('lockSwitch')));
    await tester.pumpAndSettle();
    expect(auth.calls, 3);
    expect(await db.lockEnabled(), isFalse);
  });

  testWidgets('bloqueio ligado: pede ao abrir; erro aparece na tela', (tester) async {
    tallScreen(tester);
    final auth = FakeAuth()..error = DeviceAuthException('Muitas tentativas.');
    final db = AppDatabase(NativeDatabase.memory());
    await db.setLockEnabled(true);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store, db: db, auth: auth));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lockScreen')), findsOneWidget);
    expect(find.text('Muitas tentativas.'), findsOneWidget);
    expect(find.textContaining('Mês atual'), findsNothing);

    auth.error = null;
    await tester.tap(find.text('Desbloquear'));
    await tester.pumpAndSettle();
    expect(find.text('dezembro de 2026'), findsOneWidget);
  });

  testWidgets('bloqueio: erro ao ler a preferência trava o app (não abre sem desbloquear)', (tester) async {
    tallScreen(tester);
    final auth = FakeAuth()..result = false;
    final db = _LockReadFailsDb();
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store, db: db, auth: auth));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lockScreen')), findsOneWidget);
    expect(find.text('dezembro de 2026'), findsNothing);
    expect(auth.calls, 1);

    auth.result = true;
    await tester.tap(find.text('Desbloquear'));
    await tester.pumpAndSettle();
    expect(find.text('dezembro de 2026'), findsOneWidget);

    // sem biometria nem PIN no aparelho não há como proteger: libera
    await tester.pumpWidget(const SizedBox());
    final noAuth = FakeAuth()..supported = false;
    await tester.pumpWidget(testApp(store, db: _LockReadFailsDb(), auth: noAuth));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lockScreen')), findsNothing);
    expect(find.text('dezembro de 2026'), findsOneWidget);
  });

  testWidgets('aparelho sem biometria nem PIN: não liga o bloqueio', (tester) async {
    tallScreen(tester);
    final auth = FakeAuth()..supported = false;
    final db = AppDatabase(NativeDatabase.memory());
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    await tester.pumpWidget(testApp(store, db: db, auth: auth));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Configurar Pluggy'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lockSwitch')));
    await tester.pumpAndSettle();
    expect(find.textContaining('não tem biometria nem PIN'), findsOneWidget);
    expect(await db.lockEnabled(), isFalse);
    expect(auth.calls, 0);
  });

  testWidgets('erro ao gravar a preferência do bloqueio aparece no interruptor', (tester) async {
    tallScreen(tester);
    final store = MemoryCredentialsStore(const Credentials(clientId: 'id', clientSecret: 'segredo', itemIds: [itemA]));
    final auth = FakeAuth();
    await tester.pumpWidget(testApp(store, db: _LockWriteFailsDb(), auth: auth));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Configurar Pluggy'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lockSwitch')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Não foi possível salvar a preferência'), findsOneWidget);
    expect(auth.calls, 1);
    // o interruptor não fica travado: dá para tentar de novo
    await tester.tap(find.byKey(const Key('lockSwitch')));
    await tester.pumpAndSettle();
    expect(auth.calls, 2);
  });
}

/// Banco em que ler a preferência do bloqueio falha.
class _LockReadFailsDb extends AppDatabase {
  _LockReadFailsDb() : super(NativeDatabase.memory());

  @override
  Future<bool> lockEnabled() async => throw StateError('falha ao ler');
}

/// Banco em que gravar a preferência do bloqueio falha.
class _LockWriteFailsDb extends AppDatabase {
  _LockWriteFailsDb() : super(NativeDatabase.memory());

  @override
  Future<void> setLockEnabled(bool on) async => throw StateError('disco cheio');
}
