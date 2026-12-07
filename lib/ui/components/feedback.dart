/// Retorno de uma ação: aviso no rodapé com "Desfazer".
library;

import 'package:material_ui/material_ui.dart';

/// Mostra `message` com o botão "Desfazer", que roda `undo`; se desfazer falhar, avisa.
void showUndoSnackBar(ScaffoldMessengerState messenger, String message, Future<void> Function() undo) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(
          label: 'Desfazer',
          onPressed: () async {
            try {
              await undo();
            } on Object {
              messenger.showSnackBar(const SnackBar(content: Text('Não foi possível desfazer.')));
            }
          },
        ),
      ),
    );
}
