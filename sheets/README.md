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
4. Digite seu salário na aba **Previsão**.

### Abas

| Aba | O que mostra |
|---|---|
| Previsão | Mês (o **atual** e os próximos 6), salário, liga/desliga das estimativas e as linhas da conta. No mês atual, o destaque é **"Resta no mês"**; nos próximos, **"Sobra prevista"**. A lista **Gastos do mês** traz tudo o que já está lançado (fatura que vence no mês e Pix/débitos da conta), com a caixa **É de outra pessoa?** |
| Faturas | **Fatura atual** (vence no mês) e **próxima fatura** (aberta), lado a lado: parcelas, outras compras já lançadas, estimativa do que ainda entra, total oficial (quando fechada) e os itens de cada uma, com a caixa **É de outra pessoa?** |
| Resumo | Gasto por categoria × mês anterior, maiores favorecidos, gastos × entradas em 12 meses e conferência das faturas |
| Transações | Tudo o que foi importado. **Minha categoria** é editável e o sync nunca sobrescreve essa coluna |

### Como a conta do mês é feita

Visão de caixa, ou seja, o que sai da conta no mês escolhido:

1. **Fatura do cartão que vence no mês:** dividida em **parcelas** e **outras compras** já lançadas (à vista,
   estornos, encargos).
2. **Compras que ainda vão entrar na fatura** (estimativa, por cartão): só se a fatura ainda não fechou. É a
   média das compras à vista das 3 últimas faturas fechadas × a fração do ciclo que ainda falta.
3. **Gastos na conta já feitos** (só no mês atual): Pix e débitos do mês até hoje.
4. **Gastos na conta, estimativa:** a média mensal dos gastos da conta nos últimos 3 meses × a fração do mês
   que ainda falta (o mês inteiro, num mês futuro).

**Resta / Sobra = salário − (1 + 2 + 3 + 4).** Pagamento de fatura, Pix para você mesmo e aplicações não
contam como gasto.

Na lista **Gastos do mês**, a caixa **É de outra pessoa?** serve para o que alguém te reembolsa. O item sai da
conta e dos gastos, mas continua na conferência da fatura, porque está nela de verdade:

- numa **parcela**, a caixa marca a compra inteira, com todas as parcelas, em todos os meses;
- numa **compra à vista ou num Pix**, marca só aquele item.

As caixas funcionam **em lote**: marque quantas quiser (a linha fica riscada na hora) e depois marque
**Aplicar marcações →**, ao lado do título da lista (na aba Faturas, no topo). Trocar o mês, o salário ou as opções, sincronizar e
Recalcular também aplicam o que estiver pendente.

A marca fica salva como **De outra pessoa** em "Minha categoria", na aba Transações. Lá também existe
**Transferência interna**, que tira um item dos gastos.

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
- `src/Render.js`: Previsão (com a lista "Gastos do mês") e Resumo. Não acessa a rede, então roda no `onEdit`.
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
