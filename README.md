# Controle Financeiro Open Finance

Importa transações de contas e cartões via Open Finance ([Meu Pluggy](https://meu.pluggy.ai)) e
responde: **quanto vou gastar no mês que vem e quanto me sobra do salário?** Também mostra onde o
dinheiro foi (categorias, favorecidos, evolução mensal).

## O produto: planilha-modelo do Google Sheets → [`sheets/`](sheets/README.md)

Sem servidor e sem app: cada pessoa faz uma cópia da planilha-modelo e informa as **próprias**
credenciais da Pluggy. O Apps Script importa as transações e preenche as abas Faturas (com o
mês atual e quanto resta do salário) e Resumo. Veja [`sheets/README.md`](sheets/README.md).

## v1 em Python (referência)

A primeira versão, um dashboard local em Streamlit, continua aqui como implementação de referência.
A lógica da planilha é um porte dela, e as duas foram conferidas uma contra a outra (paridade).

- `finance/pluggy.py`: cliente somente leitura da API da Pluggy (`/v2/transactions` com cursor, `/bills`).
- `finance/sync.py`: sync idempotente Pluggy → SQLite (`data/finance.db`).
- `finance/analytics.py`: classificação (gasto × entrada × movimentação interna), previsão e métricas.
- `app.py`: dashboard em Streamlit.

### Como a previsão é calculada

Para o mês escolhido (padrão: o próximo):

1. **Fatura do cartão já lançada**: compras, parcelas e estornos que a Pluggy já atribui à fatura
   que vence no mês (`creditCardMetadata.billForecastDate`).
2. **Compras que ainda vão entrar na fatura** (estimativa): média das compras à vista das 3 últimas
   faturas fechadas × fração do ciclo que ainda falta.
3. **Débitos recorrentes na conta** (estimativa): favorecidos que aparecem em ≥ 3 dos últimos 6 meses
   e em um dos 2 últimos; valor mediano. Dá para ignorar falsos positivos no dashboard.
4. **Outros gastos da conta** (estimativa): média dos últimos 3 meses de Pix/débitos não recorrentes.

**Sobra = salário informado − (1 + 2 + 3 + 4).** Pagamento de fatura, Pix para você mesmo e
aplicações são movimentações internas e não entram como gasto (evita contar o cartão duas vezes).

## Rodando

```bash
python3 -m venv .venv && .venv/bin/pip install -r requirements.txt
cp .env.example .env   # preencha as credenciais e os itemId
.venv/bin/python -m finance.sync        # baixa os dados
.venv/bin/streamlit run app.py          # abre o dashboard
.venv/bin/python -m pytest              # testes (dados sintéticos)
```

> Os `itemId` aparecem no Dashboard da Pluggy depois de autorizar o Meu Pluggy pela aplicação
> Demo (um item por banco): a API não tem endpoint para listá-los.

## Segurança

- `.env` e `data/` ficam fora do git. **Nunca** versione dados reais: este repositório é público.
- Os testes usam somente dados sintéticos.

## Planejamento

- `plano-app-financas-openfinance.md`: plano completo.
- `plans/brainstorm_v1-previsao-gastos.md`: escopo da v1.
- `plans/brainstorm_planilha-google-sheets.md`: escopo da planilha (substitui o app da v2, abandonado).
