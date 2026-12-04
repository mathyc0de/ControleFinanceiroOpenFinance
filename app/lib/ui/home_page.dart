import 'package:material_ui/material_ui.dart';

import 'config_page.dart';

/// Tela inicial provisória: as telas Mês atual, Faturas e Resumo chegam nos próximos passos.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Controle Financeiro'),
        actions: [
          IconButton(
            tooltip: 'Configurar Pluggy',
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ConfigPage())),
          ),
        ],
      ),
      body: const Center(child: Text('Credenciais configuradas. A sincronização chega no próximo passo.')),
    );
  }
}
