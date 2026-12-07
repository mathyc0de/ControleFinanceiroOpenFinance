import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'features/settings/credentials_providers.dart';
import 'ui/config_page.dart';
import 'ui/design.dart';
import 'ui/home_page.dart';
import 'ui/lock_gate.dart';

void main() {
  runApp(const ProviderScope(child: ControleFinanceiroApp()));
}

/// App de controle financeiro pessoal: chama a Pluggy direto do aparelho, sem back-end.
class ControleFinanceiroApp extends StatelessWidget {
  const ControleFinanceiroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Controle Financeiro',
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      builder: (context, child) => LockGate(child: child ?? const SizedBox.shrink()),
      home: const _Root(),
    );
  }
}

/// Sem credenciais: abre a configuração. Com credenciais: a tela inicial.
class _Root extends ConsumerWidget {
  const _Root();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final creds = ref.watch(credentialsProvider);
    return creds.when(
      loading: () => const Scaffold(body: Center(child: Spinner())),
      error: (e, _) => const ConfigPage(),
      data: (c) => c == null ? const ConfigPage() : const HomePage(),
    );
  }
}
