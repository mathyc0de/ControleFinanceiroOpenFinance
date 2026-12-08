# FinancaSync

O **FinancaSync** é um app **Android e iOS** feito em Flutter que importa as transações das suas contas e
cartões via Open Finance ([Meu Pluggy](https://meu.pluggy.ai)) e responde uma pergunta: **quanto ainda
posso gastar neste mês?**

Não tem back-end: o celular fala direto com a API da Pluggy usando as **suas** credenciais, guardadas no
armazenamento seguro do aparelho. Nenhum dado financeiro sai do telefone.

<p align="center">
  <img src="docs/screenshots/mes-atual.png" width="23%" alt="Tela Mês atual com o valor que resta no mês">
  <img src="docs/screenshots/faturas.png" width="23%" alt="Tela Faturas com a fatura atual do cartão">
  <img src="docs/screenshots/resumo.png" width="23%" alt="Tela Resumo com gastos por categoria">
  <img src="docs/screenshots/resumo-grafico.png" width="23%" alt="Gráfico de gastos e entradas no tema escuro">
</p>

## O que o app faz

- **Mês atual:** salário menos tudo o que já saiu e o que ainda vai sair no mês. O resultado é o
  **"Resta no mês"**, com o detalhe de cada parte: fatura do cartão, parcelas, Pix e débitos, e
  cobranças recorrentes.
- **Faturas:** a fatura atual e a próxima de cada cartão. Inclui as parcelas que o banco ainda não
  mandou, previstas a partir das anteriores.
- **Resumo:** onde o dinheiro foi, por categoria e por favorecido, com a evolução dos gastos e das
  entradas mês a mês. Se a soma das transações de uma fatura não bater com o total oficial do banco,
  ela aparece ali.
- **"Não contar":** tira do cálculo um gasto que não é seu, como uma compra feita para outra pessoa. Numa
  compra parcelada, vale para todas as parcelas.
- **Cobranças recorrentes:** assinaturas e contas fixas entram previstas até a cobrança chegar.
- **Classificação automática:** pagamento de fatura, Pix para você mesmo e aplicações são
  movimentações internas e não contam como gasto, para não contar o cartão duas vezes.
- **Ícone que acompanha o mês:** o anel do ícone mostra 100, 75, 50 ou 25% conforme o que resta do
  salário, com 5 pontos de tolerância (com 72% restando, o anel fica em 75%). No Android a troca acontece
  quando o app sai da tela; no iOS, com o app aberto, e o sistema avisa a cada troca.
- **Bloqueio opcional** com biometria ou PIN do aparelho, tema claro e escuro e textos em pt-BR.

## Instalar

### Android (APK)

1. Baixe o `app-release.apk` da versão mais recente em
   [Releases](https://github.com/mathyc0de/ControleFinanceiroOpenFinance/releases).
2. No celular, abra o arquivo e permita a instalação de apps de fontes desconhecidas quando o
   Android pedir.

### iOS

Ainda não há build distribuído. Compile a partir do código (abaixo), com macOS e Xcode.

### Configurar

Na primeira abertura, o app mostra um guia passo a passo:

1. Crie uma conta no [Meu Pluggy](https://meu.pluggy.ai) e conecte seus bancos. É gratuito para uso
   pessoal.
2. No [Dashboard da Pluggy](https://dashboard.pluggy.ai), crie uma aplicação e copie o **Client ID** e o
   **Client Secret**.
3. Conecte o "MeuPluggy" na aplicação Demo do Dashboard e copie o **Item ID** de cada banco.
4. Cole os dados no app, toque em **Testar conexão** e depois em **Salvar**.

Quer só ver o app funcionando, sem conta na Pluggy? Rode em **modo demonstração**, com dados fictícios:

```bash
flutter run --dart-define=DEMO=true
```

## Compilar a partir do código

Requisitos: Flutter **3.50.1** (Dart 3.14). Para Android, o Android SDK e o JDK 17; para iOS, macOS com
Xcode.

```bash
git clone https://github.com/mathyc0de/ControleFinanceiroOpenFinance.git
cd ControleFinanceiroOpenFinance
flutter pub get
flutter run                        # emulador ou aparelho conectado
flutter build apk --release        # gera build/app/outputs/flutter-apk/app-release.apk
flutter build ios --release        # só no macOS
```

## Arquitetura

```
lib/
  app/        raiz do app, tema e providers de infraestrutura (banco, relógio, cliente HTTP)
  domain/     regras de negócio em Dart puro: classificação, ciclos de fatura, parcelas,
              recorrentes, previsão do mês e resumo
  data/       cliente da API da Pluggy, leitura do JSON, banco local (drift/SQLite),
              credenciais (armazenamento seguro), biometria e sync
  features/   uma pasta por tela (month, bills, summary, recurring, settings, sync, lock...),
              com as telas e o estado delas (Riverpod)
  ui/         sistema visual: tokens de cor, tipografia, espaço e raio, e componentes
  demo/       dados fictícios e uma Pluggy simulada para o modo demonstração
```

- **Camadas:** `domain/` não importa Flutter, drift nem http, então as regras de dinheiro são testadas
  como funções puras. A UI nunca acessa o banco direto: lê o estado pelos providers de cada feature.
- **Sync:** o sync é idempotente. Busca contas, transações (paginação por cursor) e faturas, mescla com o
  que já está no aparelho e registra cada execução num log. Uma falha num banco não derruba os outros.
- **Dados do usuário:** as marcações ("Não contar", recorrentes) ficam numa tabela à parte, então o sync
  nunca as sobrescreve.
- **Dinheiro e datas:** os valores são arredondados para centavos a cada soma, e as datas seguem o horário de Brasília.
- **Injeção de dependências:** o relógio, o banco, o cliente HTTP, as credenciais e a biometria são
  providers sobrescrevíveis. Os testes usam um banco em memória e uma Pluggy falsa.

Principais pacotes: `flutter_riverpod`, `drift`, `http`, `flutter_secure_storage`, `local_auth` e
`fl_chart`.

## Testes e qualidade

```bash
flutter analyze --fatal-infos
flutter test                                      # domínio, dados, telas e migrações do banco
flutter test --tags screenshots --run-skipped     # regera os prints de docs/screenshots/
```

- **CI:** o [CI](.github/workflows/app.yml) confere formatação, analyze e testes, verifica se o código
  gerado do drift está em dia e compila o APK e o iOS (sem assinatura).
- **Ícone:** o "anel do mês" é desenhado em quatro níveis por `tool/icone/gerar_icone.py` (Pillow), que
  também gera os ícones alternativos do Android e do iOS. Depois dele, rode `dart run flutter_launcher_icons`
  para o ícone principal (75%).
- **Mudança no banco local:** ao mudar as tabelas em `lib/data/db.dart`, gere o código de novo com
  `dart run build_runner build` e suba o `schemaVersion` com a migração e o teste dela.

## Privacidade

- As credenciais ficam só no aparelho (Keychain/Keystore), e o app só fala com `api.pluggy.ai`.
- Os prints e os testes usam apenas dados fictícios.

## Histórico

O projeto começou como um dashboard em Python e depois virou uma planilha do Google Sheets. As duas
versões foram protótipos das regras de negócio e foram removidas do repositório, mas continuam no
histórico do git. O plano do app e as regras detalhadas estão em
[`plans/plano-app-mobile.md`](plans/plano-app-mobile.md).

## Licença

[GPL-2.0](LICENSE). A fonte Inter é distribuída sob a [SIL Open Font License](assets/fonts/inter/OFL.txt).
