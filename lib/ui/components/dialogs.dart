/// Alertas e os estilos dos botões deles.
library;

import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/typography.dart';

/// Alerta no estilo do iOS: título centrado, mensagem e dois botões lado a lado.
class AppAlert extends StatelessWidget {
  const AppAlert({super.key, required this.title, this.message, this.content, required this.actions});

  final String title;
  final String? message;
  final Widget? content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      title: Text(title, textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (message != null)
            Text(
              message!,
              textAlign: TextAlign.center,
              style: AppText.footnote.copyWith(color: c.labelSecondary),
            ),
          if (content != null) ...[const SizedBox(height: 12), content!],
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      actions: [
        Row(
          children: [
            for (final (i, a) in actions.indexed) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: a)],
          ],
        ),
      ],
    );
  }
}

/// Botão cinza (cancelar) para alertas e folhas.
ButtonStyle grayButton(BuildContext context) => TextButton.styleFrom(
  backgroundColor: context.colors.fillSecondary,
  foregroundColor: context.colors.accent,
  textStyle: AppText.headline,
  shape: const StadiumBorder(),
  minimumSize: const Size(64, 44),
);

/// Botão preenchido vermelho (apagar).
ButtonStyle destructiveButton(BuildContext context) => FilledButton.styleFrom(
  backgroundColor: context.colors.negative,
  foregroundColor: const Color(0xFFFFFFFF),
  textStyle: AppText.headline,
  shape: const StadiumBorder(),
  minimumSize: const Size(64, 44),
);
