import 'package:material_ui/material_ui.dart';

import '../../ui/design.dart';

/// Passo a passo para obter as credenciais.
class CredentialsGuide extends StatelessWidget {
  const CredentialsGuide({super.key, this.initiallyExpanded = false});

  /// Aberto na primeira vez (ainda sem credenciais).
  final bool initiallyExpanded;

  static const steps = <(String, String)>[
    (
      '1. Conecte seus bancos no Meu Pluggy',
      'Em meu.pluggy.ai (gratuito para uso pessoal), crie sua conta e conecte suas contas e cartões '
          '(consentimento do Open Finance).',
    ),
    (
      '2. Crie suas credenciais de desenvolvedor',
      'No Dashboard da Pluggy (dashboard.pluggy.ai), crie uma conta. Em Customization/Personalização → '
          'Conectores, adicione o conector "MeuPluggy" ANTES de criar a aplicação. Depois crie uma aplicação '
          '(Development) e copie o Client ID e o Client Secret.',
    ),
    (
      '3. Gere os Item IDs (um por banco)',
      'Na aplicação Demo do Dashboard, conecte o "MeuPluggy" e autorize sua conta. Isso cria um item por '
          'banco. Copie o Item ID de cada um (formato xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx).',
    ),
    (
      '4. Cole tudo aqui',
      'Client ID, Client Secret e os Item IDs (um por linha) → Testar conexão → Salvar. As credenciais ficam '
          'só neste aparelho, no armazenamento seguro do sistema, e o app só fala com api.pluggy.ai.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      initiallyExpanded: initiallyExpanded,
      leading: const IconTile(Icons.help_rounded, tone: Tone.blue),
      title: const Text('Como obter as credenciais'),
      childrenPadding: const EdgeInsets.fromLTRB(AppSpace.lg, 0, AppSpace.lg, AppSpace.lg),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (title, body) in steps) ...[
          Text(title, style: AppText.headline.copyWith(color: context.colors.label)),
          const SizedBox(height: AppSpace.xs),
          SelectableText(body, style: AppText.subheadline.copyWith(color: context.colors.labelSecondary)),
          const SizedBox(height: AppSpace.md),
        ],
        Text(
          'O Meu Pluggy atualiza os dados dos bancos cerca de 1 vez por dia.',
          style: AppText.footnote.copyWith(color: context.colors.labelSecondary),
        ),
      ],
    );
  }
}
