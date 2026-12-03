# Plano: app mobile (Flutter, sem back-end)

**Data:** 2026-12-02. Este documento é o ponto de partida de uma sessão nova: tem o contexto, as decisões e
os passos. Para retomar, leia este arquivo e, depois, só os arquivos citados no passo atual.

---

## 1. Decisões já tomadas (não reabrir)

- **App Flutter, sem back-end.** O celular chama `https://api.pluggy.ai` direto, com o Client ID, o Secret e
  os Item IDs **do próprio usuário**, guardados no aparelho (secure storage). É o mesmo modelo de confiança
  da planilha: ninguém além da própria pessoa guarda as credenciais dela.
- **A planilha (`sheets/`) é o protótipo e a especificação.** O comportamento a portar está em
  `sheets/src/Analytics.js` (lógica pura) e nos testes `sheets/test/*.test.js`.
- **Desempenho:** não otimizar a planilha. A lentidão dela é o motivo do app.
- **Repositório público:** nada de dados reais (valores, estabelecimentos, nomes de banco do usuário,
  itemId/accountId, IDs de planilha) em código, testes, docs, issues ou PRs. Use só dados sintéticos e varra o
  diff antes de cada commit.
- **Fluxo de trabalho:** autônomo, em português, issue → branch/commit → PR. Nunca fazer merge.
- **Abandonado:** o app com back-end compartilhado (`plans/brainstorm_v2-app-celular.md`). Não reaproveitar
  aquela arquitetura.

## 2. Estado atual (fim da sessão de 2026-12-01)

- Branch `feat/sheets`, com o PR #7 aberto contra `main`. Os commits das issues #8–#14 estão nela.
- **Feito na planilha:**
  - #12: valor em reais nas compras em moeda estrangeira (`amountInAccountCurrency`);
  - #13: avisos quando um banco não traz dados;
  - #14: as abas Previsão e Transações saíram; o salário e o "Resta no mês" estão na aba Faturas.
- **Não verificado:** a migração da #14 na planilha pessoal real. O usuário precisa abrir a planilha uma vez.
- **Pendentes:** #15 ("É de outra pessoa?" vira "Não contar") e #16 (cobranças recorrentes).
  **Recomendação:** implementar as duas direto no app (passos 6 e 7) e fechar as issues na planilha como
  "movidas para o app". Confirmar isso com o usuário antes.
- **Ambiente:**
  - Flutter e Dart 3.12 instalados; Android SDK em `~/Android/Sdk`.
  - O `.env` na raiz tem as credenciais reais da Pluggy. Serve só para sondar a API localmente, com
    `.venv/bin/python -I` e scripts no scratchpad.

## 3. Escopo da v1 do app

**Entra** (é o que a planilha faz hoje, mais as issues #15 e #16):

1. **Configuração:**
   - Client ID, Secret e Item IDs;
   - "Testar conexão", com o status e os avisos de cada banco;
   - guia curto de como obter as credenciais (texto de `guideLines_` em `sheets/src/Layout.js`).
2. **Sincronização** ao abrir o app e com puxar para atualizar. Merge idempotente:
   - preserva as marcações do usuário e o histórico antigo;
   - remove pendentes que sumiram, só das contas que sincronizaram.
3. **Tela "Mês atual":** salário, gastos do mês, "Resta no mês" e o detalhamento (`forecastMonth` no mês
   atual).
4. **Tela "Faturas":** fatura atual e próxima, com totais (`billView`), itens e o total oficial do banco.
5. **"Não contar"** (#15): tira um item do cálculo. Numa parcela, vale para a compra inteira (`itemKey`).
   Diferente da planilha, vale também para Pix e débitos da conta, que voltam a ter lista própria.
6. **Recorrentes** (#16):
   - marcar uma cobrança como recorrente, ou criar uma à mão (nome, valor e cartão);
   - a recorrente aparece prevista na próxima fatura;
   - quando a cobrança real chega, ela substitui a prevista (mesmo cartão, descrição parecida, mesmo ciclo),
     e vale o valor real.
7. **Resumo:** gasto por categoria × mês anterior, maiores favorecidos, série de 12 meses e conferência das
   faturas.
8. **Avisos de sync** visíveis (`itemWarnings` e `accountWarnings`).

**Fica fora da v1:** sync em segundo plano, notificações, iOS, publicação em loja, editar categorias
livremente, orçamentos e vários usuários num mesmo aparelho.

## 4. Arquitetura

```
app/                         (projeto Flutter na raiz do repo; pacote: controle_financeiro)
  lib/
    domain/                  porte 1:1 de sheets/src/Analytics.js (Dart puro, sem Flutter)
      models.dart            Tx, Account, Bill, Item, ClassifiedTx
      dates.dart             localDateOf, monthOf, monthAdd, monthLabel… (Brasil = UTC−3 fixo)
      normalize.dart         normalizePluggyTx, amountInAccountCurrency, normalizeBill/Account, counterpartyOf
      classify.dart          classifyTx/All, purchaseKey, itemKey, categoryPt
      cycles.dart            closingDate, makeCycle, cycleFromBills, cardCycles
      forecast.dart          billView, forecastMonth
      summary.dart           byCategory, topCounterparties, monthlySeries, billCheck
      warnings.dart          bankLabel, itemWarnings, accountWarnings
      merge.dart             mergeTransactions, mergeBills
      recurring.dart         (novo, #16)
    data/
      pluggy_client.dart     auth, /items/{id}, /accounts, /v2/transactions (cursor), /bills; retry em 429/5xx
      credentials.dart       flutter_secure_storage
      db.dart                drift (SQLite): transactions, accounts, bills, user_marks, recurring, sync_log
      sync.dart              porte de runSync_ (sheets/src/Main.js)
    ui/                      telas: mes_atual, faturas, resumo, config; providers com Riverpod
  test/domain/               porte de sheets/test/analytics.test.js (os mesmos casos sintéticos)
```

- **Pacotes:**
  - estado: `flutter_riverpod`;
  - HTTP: `http`, com cliente injetável para os testes;
  - banco local: `drift` e `sqlite3_flutter_libs`;
  - credenciais: `flutter_secure_storage`;
  - formatação: `intl` (pt_BR e R$);
  - gráficos: `fl_chart`.
- **Marcações do usuário** (Não contar, categoria, recorrente) ficam numa tabela à parte, chaveada por
  `itemKey` ou `id`, e não nas linhas de transação. Assim o sync nunca as sobrescreve.
- **Plataforma:** Android primeiro, distribuído por APK (`flutter build apk`).

## 5. Fatos da API da Pluggy (verificados com dados reais)

- `POST /auth` com `{clientId, clientSecret}` devolve `apiKey`, que vai no header `X-API-KEY`.
- `GET /items` **não existe**: os Item IDs vêm da configuração do usuário. No Meu Pluggy, cada banco tem o
  próprio item.
- O antigo `GET /transactions` foi descontinuado. Use `GET /v2/transactions?accountId=…`, que pagina por
  cursor: `next` já vem pronto como query string. Ele devolve todo o histórico, inclusive as parcelas
  futuras (`PENDING`, com `creditCardMetadata.billForecastDate`).
- **Moeda estrangeira:** `amount` vem na moeda da compra (ex.: 20, com `currencyCode` USD). O valor em reais
  está em `amountInAccountCurrency`.
- **Cartão sem dados:** há instituição que devolve cartão com saldo usado e **0 transações e 0 faturas**,
  mesmo com o item `UPDATED`. O app só avisa e não inventa valor (decisão do usuário).
- **Status do item:** `OUTDATED` quer dizer que a última atualização falhou. Também vale olhar
  `executionStatus`, `error`, `consentExpiresAt` e `lastUpdatedAt`.
- O Meu Pluggy não aceita refresh forçado e atualiza cerca de 1x por dia.
- **CORS:** irrelevante, porque o app é nativo. Só importaria numa versão web.

## 6. Passos (cada um vira uma issue e um commit ou PR)

| # | Passo | Pronto quando |
|---|---|---|
| 0 | Branch `feat/mobile` a partir de `feat/sheets`; `flutter create app` (só Android); lint; `.gitignore` sem segredos | `flutter analyze` e `flutter test` passam |
| 1 | **Domínio:** porte do `Analytics.js` para `lib/domain/` | Todos os casos de `analytics.test.js` portados e passando |
| 2 | Cliente da Pluggy + credenciais + tela de configuração com "Testar conexão" | Testes com `http` mockado (paginação, 401, 429, moeda estrangeira); no aparelho, testar com credenciais reais |
| 3 | Banco local (drift) + sync + log de sync | Testes do merge: marcações preservadas, pendentes removidas só das contas sincronizadas, histórico mantido |
| 4 | Tela "Mês atual" (salário, gastos, "Resta no mês", detalhamento) + lista de itens do mês | Valores iguais aos da aba Faturas da planilha para os mesmos dados |
| 5 | Tela "Faturas" (atual e próxima) | Iguais à planilha |
| 6 | "Não contar" (#15) nas listas do mês e das faturas | Teste: uma parcela marca a compra inteira; à vista e Pix marcam só o item; sobrevive ao sync |
| 7 | Recorrentes (#16) | Testes: prevista sem a real; prevista + real (não duplica); real com valor diferente |
| 8 | Tela "Resumo" com gráficos | Iguais à aba Resumo |
| 9 | Avisos de sync na interface + APK release instalado no celular | O usuário usa no dia a dia |

**Paridade:** nos passos 4, 5 e 8, compare com a planilha usando os dados reais **localmente**. Faça isso só
no scratchpad ou no aparelho, nunca em teste commitado.

## 7. Perguntas em aberto (perguntar quando chegar o passo)

- #15 e #16: implementar só no app (recomendado) ou terminar também na planilha?
- Só Android, ou iOS e web também? Recomendação: só Android na v1.
- Distribuição para amigos e família: APK direto ou loja?
- Editar categoria livremente ("Minha categoria") entra na v1? Hoje está fora.
- Sync em segundo plano (WorkManager) na v1.1?

## 8. Prompt sugerido para a próxima sessão

> Leia `plans/plano-app-mobile.md` e comece pelo passo 0. Siga o fluxo issue → commit → PR, em português,
> sem dados reais no repositório.
