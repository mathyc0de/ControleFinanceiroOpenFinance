import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'demo/demo.dart';

Future<void> main() async {
  // `demoMode` é constante: no build normal o compilador descarta o ramo da demonstração
  if (demoMode) {
    WidgetsFlutterBinding.ensureInitialized();
    runApp(ProviderScope(overrides: await demoOverrides(), child: const ControleFinanceiroApp()));
    return;
  }
  runApp(const ProviderScope(child: ControleFinanceiroApp()));
}
