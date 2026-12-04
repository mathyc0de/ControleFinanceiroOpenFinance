// Banco local: preferências e migração de schema.
import 'dart:io';

import 'package:controle_financeiro/data/db.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('salário: vazio, salvo, trocado e apagado', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    expect(await db.salary(), isNull);
    await db.setSalary(5000.5);
    expect(await db.salary(), 5000.5);
    await db.setSalary(6000);
    expect(await db.salary(), 6000);
    await db.setSalary(null);
    expect(await db.salary(), isNull);
  });

  test('migração v1 → v2 cria a tabela de preferências e mantém os dados', () async {
    final dir = await Directory.systemTemp.createTemp('db_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // monta um banco v1: o schema atual sem app_settings e com user_version = 1
    final v1 = AppDatabase(NativeDatabase(file));
    await v1.setIgnored('compra', true);
    await v1.customStatement('DROP TABLE app_settings');
    await v1.customStatement('PRAGMA user_version = 1');
    await v1.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect(await db.ignoredKeys(), {'compra'});
    await db.setSalary(3000);
    expect(await db.salary(), 3000);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 2);
  });
}
