# Planilha-modelo (Google Sheets + Apps Script)

Uma planilha do Google que importa suas transações via Open Finance ([Meu Pluggy](https://meu.pluggy.ai)) e
mostra **quanto você vai gastar no mês que vem e quanto sobra do salário**. Não tem servidor nem app: cada
pessoa faz uma cópia do modelo e usa as **próprias** credenciais da Pluggy.

## Para quem vai usar

1. Abra o link do modelo e clique em **Fazer uma cópia**.
2. Siga a aba **Como começar** da sua cópia. Ela explica como:
   - conectar seus bancos no Meu Pluggy;
   - criar o Client ID e o Secret no Dashboard da Pluggy;
   - gerar os Item IDs (um por banco).
3. Menu **💸 Finanças → Configurar credenciais da Pluggy**, depois **Testar conexão** e **Salvar e sincronizar**.
   - Na primeira vez o Google mostra "app não verificado": é o script da sua própria cópia. Clique em
     **Avançado → Acessar (não seguro) → Permitir**.
4. Digite seu salário na aba **Faturas**.

### Abas

| Aba | O que mostra |
|---|---|
| Faturas | No topo, o **mês atual**: salário, **gastos do mês** e **"Resta no mês"**, com o detalhamento ao lado. Abaixo, a **fatura atual** (vence no mês) e a **próxima fatura** (aberta), lado a lado: parcelas, outras compras já lançadas, estimativa do que ainda entra, total oficial (quando fechada) e os itens de cada uma, com a caixa **É de outra pessoa?** |
| Resumo | Gasto por categoria × mês anterior, maiores favorecidos, gastos × entradas em 12 meses e conferência das faturas |

As transações importadas ficam na aba oculta `_transacoes`, junto com as outras abas de dados (`_contas`,
`_faturas` e `_sync`).

### Como a conta do mês é feita

Visão de caixa, ou seja, o que sai da conta no mês atual:

1. **Fatura do cartão que vence no mês:** dividida em **parcelas** e **outras compras** já lançadas (à vista,
   estornos, encargos).
2. **Compras que ainda vão entrar na fatura** (estimativa, por cartão): só se a fatura ainda não fechou. É a
   média das compras à vista das 3 últimas faturas fechadas × a fração do ciclo que ainda falta.
3. **Gastos na conta já feitos:** Pix e débitos do mês até hoje.
4. **Gastos na conta, estimativa:** a média mensal dos gastos da conta nos últimos 3 meses × a fração do mês
   que ainda falta.

**Resta no mês = salário − (1 + 2 + 3 + 4).** Pagamento de fatura, Pix para você mesmo e aplicações não
contam como gasto.

Nas listas das faturas, a caixa **É de outra pessoa?** serve para o que alguém te reembolsa. O item sai dos
gastos, mas continua na conferência da fatura, porque está nela de verdade:

- numa **parcela**, a caixa marca a compra inteira, com todas as parcelas, em todos os meses;
- numa **compra à vista**, marca só aquele item.

As caixas funcionam **em lote**: marque quantas quiser (a linha fica riscada na hora) e depois marque
**Aplicar marcações →**, no topo da aba. Mudar o salário, sincronizar e Recalcular também aplicam o que
estiver pendente.

A marca fica salva como **De outra pessoa** na coluna "Minha categoria" da aba oculta `_transacoes`.

### Atualizando de uma versão anterior

Ao abrir, a planilha se atualiza sozinha: a aba **Transações** vira a aba oculta `_transacoes` (com os dados e
as categorias), a aba **Previsão** é apagada e o salário vai para a aba **Faturas**. Marcações pendentes são
aplicadas antes.

### Privacidade

- As credenciais ficam nas *User Properties* do script da sua cópia: só você as vê, nunca vão para células e
  nunca voltam para o navegador.
- O script só se comunica com `api.pluggy.ai`. Os escopos pedidos são o mínimo necessário: só esta planilha,
  requisições externas, gatilhos e diálogos.
- Quem tiver acesso à sua cópia vê suas transações. Não compartilhe a sua cópia.

## Para quem vai desenvolver

```bash
cd sheets
npm test            # lógica pura + fluxo completo num simulador do Apps Script (dados sintéticos)
npx @google/clasp login
npm run push        # envia src/ para os projetos em .clasp.modelo.json e .clasp.pessoal.json
```

- `src/Analytics.js`: lógica pura (classificação, previsão, métricas). É um porte de `finance/analytics.py`
  e roda em Node.
- `src/Pluggy.js`: cliente da API (UrlFetchApp), com `/v2/transactions` por cursor e `/bills`.
- `src/Store.js` e `src/Layout.js`: abas, formatos e intervalos nomeados. A planilha se monta sozinha no
  `onOpen`.
- `src/Render.js`: Faturas (com o mês atual no topo) e Resumo. Não acessa a rede, então roda no `onEdit`.
- `src/Main.js`: menu, sync, gatilhos e o diálogo de configuração (`src/Config.html`).
- `test/gas-mock.js`: simulador dos serviços do Apps Script. Recusa métodos que não existem, para pegar erro de
  digitação antes de subir.

Os arquivos `.clasp*.json` têm os IDs das planilhas e ficam fora do git. Para criar o seu:

```bash
npx @google/clasp create-script --type sheets --title "Controle Financeiro" --rootDir src
mv .clasp.json .clasp.modelo.json
```

### Limitações conhecidas

- O `/items` da Pluggy não lista itens, então os Item IDs são colados à mão.
- O Meu Pluggy atualiza os bancos 1x por dia e não aceita atualização forçada.
- Fuso fixo de Brasília (UTC−3), já que não há horário de verão desde 2019.
