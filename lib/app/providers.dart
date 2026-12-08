/// Injeção de dependências (Riverpod): banco, Pluggy, credenciais, biometria e relógio.
/// Os testes sobrescrevem estes providers; o estado de cada tela fica em
/// `features/*/..._providers.dart`.
library;

import 'dart:async';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/credentials.dart';
import '../data/db.dart';
import '../data/device_auth.dart';
import '../data/pluggy_client.dart';
import '../domain/domain.dart';

final credentialsStoreProvider = Provider<CredentialsStore>((ref) => SecureCredentialsStore());

/// Cria um cliente da Pluggy para as credenciais dadas.
final pluggyClientFactoryProvider = Provider<PluggyClient Function(Credentials)>(
  (ref) =>
      (c) => PluggyClient(clientId: c.clientId, clientSecret: c.clientSecret),
);

/// Banco local. Os testes sobrescrevem com um banco em memória.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(driftDatabase(name: 'controle_financeiro'));
  ref.onDispose(db.close);
  return db;
});

/// Biometria/PIN do aparelho (os testes trocam por uma versão simulada).
final deviceAuthProvider = Provider<DeviceAuth>((ref) => LocalDeviceAuth());

/// Modo demonstração (`--dart-define=DEMO=true`): mostra o selo "Demonstração".
final demoModeProvider = Provider<bool>((ref) => false);

/// Relógio do app (os testes fixam a data).
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Hoje em Brasília ('YYYY-MM-DD'). As telas do mês e das faturas dependem dele, e não
/// do relógio lido uma vez: ele vira sozinho à meia-noite e é relido quando o app volta
/// ao primeiro plano (`HomePage`), para o app aberto há dias não mostrar o mês velho.
final todayProvider = Provider<String>((ref) {
  final now = ref.watch(clockProvider)().toUtc();
  final today = todayLocal(now);
  final midnight = DateTime.parse('${today}T00:00:00Z').add(const Duration(days: 1)).add(brtOffset);
  final timer = Timer(midnight.difference(now) + const Duration(seconds: 1), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return today;
});
