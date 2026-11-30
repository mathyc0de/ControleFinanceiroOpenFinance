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
| Previsão | Mês (próximos 6), salário, liga/desliga das estimativas, linhas da previsão (com o **total das parcelas**), **sobra** e a lista de parcelas. Na lista, a caixa **É de outra pessoa?** tira da previsão e dos gastos todas as parcelas de uma compra que alguém te reembolsa |
| Resumo | Gasto por categoria × mês anterior, maiores favorecidos, gastos × entradas em 12 meses, conferência das faturas |
| Transações | Tudo o que foi importado. **Minha categoria** é editável e o sync nunca sobrescreve essa coluna |
| Recorrentes | Débitos da conta que se repetem todo mês; marque **Ignorar** no que não é gasto fixo |

### Como a previsão é calculada

Para o mês escolhido:

1. **Fatura já lançada:** separada em **parcelas** e **outras compras** (à vista, estornos, encargos) que a
   Pluggy já atribui à fatura que vence no mês.
2. **Compras que ainda vão entrar** (estimativa, por cartão): média das compras à vista das 3 últimas faturas
   fechadas × a fração do ciclo que ainda falta.
3. **Débitos recorrentes na conta** (estimativa): favorecidos que aparecem em pelo menos 3 dos últimos 6 meses
   e em um dos 2 últimos. Usa o valor mediano.
4. **Outros gastos da conta** (estimativa): média dos últimos 3 meses de Pix e débitos que não são recorrentes.

**Sobra = salário − (1 + 2 + 3 + 4).** Pagamento de fatura, Pix para você mesmo e aplicações não contam como
gasto. Em "Minha categoria", **Transferência interna** tira a transação dos gastos, e **De outra pessoa** marca
compras de terceiros: elas saem da previsão e dos gastos, mas continuam na conferência da fatura.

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
- `src/Render.js`: Previsão, Resumo e Recorrentes. Não acessa a rede, então roda no `onEdit`.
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
