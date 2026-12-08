# Plano: app mobile (Flutter, sem back-end)

**Data:** 2026-12-02 (regras de negócio fechadas em 2026-12-04, seção 3.1). Este documento é o ponto de partida de uma sessão nova: tem o contexto, as decisões e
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
- **Plataformas: Android e iOS** (decisão de 2026-12-04). Nada de pacote só Android; o build de iOS
  exige macOS/Xcode, então ele é conferido num CI com runner macOS (o ambiente local é Linux).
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
  - Flutter 3.50.1 (Dart 3.14) instalado, a mesma versão fixada no CI; Android SDK em `~/Android/Sdk`.
  - O `.env` na raiz tem as credenciais reais da Pluggy. Serve só para sondar a API localmente, com
    `.venv/bin/python -I` e scripts no scratchpad.

## 3. Escopo da v1 do app

**Entra** (é o que a planilha faz hoje, mais as issues #15 e #16, orçamento, assinaturas automáticas e
faturas futuras; as regras de cada item estão na seção 3.1):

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
9. **Orçamento por categoria**, com aviso em 80% e 100%.
10. **Assinaturas automáticas:** o app sugere recorrentes; a pessoa confirma.
11. **Faturas dos próximos meses:** projeção com parcelas conhecidas e recorrentes.
12. **Bloqueio opcional** com biometria ou PIN do aparelho.

**Fica fora da v1:** sync em segundo plano, notificações push (só notificação local depois do sync),
publicação em loja, categoria própria e regras de categorização, LLM e vários usuários num mesmo aparelho.

### 3.1 Regras de negócio (decididas pelo usuário em 2026-12-04)

**Salário.** Valor fixo informado nas configurações; vale para todos os meses até a pessoa mudar.

**"Não contar" (#15).**
- Tira o item de **tudo**: "Resta no mês", faturas (atual, próxima e futuras), Resumo e orçamento.
- Ele continua visível nas listas, riscado, e pode ser desmarcado.
- Numa parcela, vale para a compra inteira (`itemKey`). À vista, Pix e débito: só o item.
- A conferência com o total oficial da fatura (`billCheck`) continua com o valor bruto.

**Recorrentes (#16): no cartão e na conta corrente.**
- Campos: nome, valor, conta (um cartão ou uma conta corrente) e o texto usado para reconhecer a cobrança
  (por padrão, o favorecido ou a descrição base da transação que a originou).
- Origem: marcar uma transação existente, criar à mão ou confirmar uma sugestão (ver "Assinaturas").
- **Cartão:** a recorrente entra como item previsto em cada fatura ainda aberta daquele cartão.
- **Conta:** entra como saída prevista no mês, no "Resta no mês".
- **Casamento com a real:** mesma conta, descrição que contém o texto de reconhecimento (sem diferenciar
  maiúsculas nem acentos) e mesmo ciclo (o mesmo `billMonth` no cartão, o mesmo mês na conta). Achou: a
  prevista some e vale o **valor real**, mesmo que diferente.
- **Não chegou:** quando a fatura fecha (cartão) ou o mês acaba (conta) sem a real, a prevista some daquele
  ciclo e continua prevista no seguinte.
- **Sem dupla contagem nas estimativas:** transações que casam com uma recorrente ficam fora das médias
  (a de "gastos na conta — estimativa"; a de compras à vista no cartão saiu do app em 05/12/2026).

**Assinaturas automáticas.**
- O app **sugere**; a pessoa confirma ou dispensa. Ao confirmar, vira recorrente com o valor da última
  cobrança. Dispensar vale para sempre (chave: conta + favorecido normalizado).
- Critério de detecção: favorecido normalizado igual, compra não parcelada, presente em pelo menos 3 dos
  últimos 4 meses (um deles entre os 2 últimos) e todos os valores a até ±15% da mediana. Transações
  internas e "Não contar" ficam de fora.

**Faturas dos próximos meses.**
- Atual e próxima: parcelas e compras já lançadas + recorrentes previstas, **sem** a estimativa de compras
  à vista da planilha (decisão de 05/12/2026: não é confiável; vale também para a fatura do cartão no
  "Mês atual"). A estimativa de gastos na conta continua.
- Depois da próxima, só o que é certo ou quase: parcelas já conhecidas + recorrentes do cartão. **Sem**
  estimativa de compras à vista.
- Horizonte: até o mês da última parcela conhecida, no máximo 12 meses à frente.
- **Parcelas que o banco ainda não mandou:** há banco que só envia cada parcela quando ela entra na fatura
  (a "1/10" sozinha). O app prevê as que faltam com o valor da última conhecida, uma por fatura, só nas
  faturas abertas, marcadas "prevista"; a real substitui a prevista quando chega. A parcela é reconhecida
  por cartão + descrição + total + número + fatura esperada (a da 1ª parcela + n − 1 meses), sem a data
  da compra (há banco que a muda entre parcelas) e sem exigir o mesmo valor (a 1ª pode ter juros); duas
  compras iguais no mesmo ciclo são separadas pelo valor mais próximo. Ficam fora do resumo e das recorrentes; "Não contar" na compra vale para elas.

**Orçamento.**
- Um limite por **categoria da Pluggy** (traduzida por `categoryPt`); sem categoria → "Outros".
- O limite é **fixo**: vale para todos os meses até ser mudado, e mudar não altera os meses passados.
  Guarde o histórico de alterações com a data de vigência.
- **Mês do gasto = data da transação** (data da compra; numa parcelada, a data de cada parcela), igual ao
  Resumo (`spentUntil`/`byCategory`). Estornos reduzem o gasto. Movimentações internas e "Não contar" não
  contam.
- **Avisos** em 80% e 100%, com notificação local depois do sync. Cada limiar avisa uma vez por categoria e
  por mês.

**Bloqueio.** Opcional, desligado por padrão. Quando ligado, pede biometria ou PIN do aparelho
(`local_auth`) ao abrir o app e ao voltar do segundo plano.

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
  - gráficos: `fl_chart`;
  - bloqueio: `local_auth`; avisos do orçamento: `flutter_local_notifications`.
- **Marcações do usuário** (Não contar, categoria, recorrente) ficam numa tabela à parte, chaveada por
  `itemKey` ou `id`, e não nas linhas de transação. Assim o sync nunca as sobrescreve.
- **Plataformas:** Android (APK, `flutter build apk`) e iOS. Só pacotes com suporte às duas. O iOS é
  compilado e testado no GitHub Actions (`macos-latest`), porque o ambiente local é Linux.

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
| 0 | Branch `feat/mobile` a partir de `feat/sheets`; `flutter create app` (Android e iOS); lint; `.gitignore` sem segredos | `flutter analyze` e `flutter test` passam |
| 1 | **Domínio:** porte do `Analytics.js` para `lib/domain/` | Todos os casos de `analytics.test.js` portados e passando |
| 2 | Cliente da Pluggy + credenciais + tela de configuração com "Testar conexão" | Testes com `http` mockado (paginação, 401, 429, moeda estrangeira); no aparelho, testar com credenciais reais |
| 3 | Banco local (drift) + sync + log de sync | Testes do merge: marcações preservadas, pendentes removidas só das contas sincronizadas, histórico mantido |
| 4 | Tela "Mês atual" (salário, gastos, "Resta no mês", detalhamento) + lista de itens do mês | Valores iguais aos da aba Faturas da planilha para os mesmos dados |
| 5 | Tela "Faturas" (atual e próxima) | Iguais à planilha |
| 6 | "Não contar" (#15) nas listas do mês e das faturas | Teste: uma parcela marca a compra inteira; à vista e Pix marcam só o item; sobrevive ao sync |
| 7 | Recorrentes (#16) | Testes: prevista sem a real; prevista + real (não duplica); real com valor diferente |
| 8 | Tela "Resumo" com gráficos | Iguais à aba Resumo |
| 9 | Avisos de sync na interface + bloqueio opcional (biometria/PIN) | Avisos visíveis; bloqueio liga e desliga |
| 10 | Orçamento por categoria + avisos de 80% e 100% | Testes: mês pela data, estorno reduz, "Não contar" e internas fora, limite com vigência, aviso só uma vez |
| 11 | Assinaturas automáticas (sugestões) | Testes: detecta 3 de 4 meses e ±15%; ignora parceladas; dispensada não volta |
| 12 | Faturas dos próximos meses | Testes: parcelas + recorrentes, sem estimativa, horizonte até a última parcela (máx. 12) |
| 13 | CI (Android + iOS no macOS) + APK release instalado no celular | CI verde nas duas plataformas; o usuário usa no dia a dia |

**Paridade:** nos passos 4, 5 e 8, compare com a planilha usando os dados reais **localmente**. Faça isso só
no scratchpad ou no aparelho, nunca em teste commitado.

## 7. Perguntas

**Respondidas em 2026-12-04:**
- #15 e #16 ficam só no app; as issues da planilha fecham como "movidas para o app".
- Plataformas: Android e iOS.
- Categoria própria e regras de categorização: fora da v1.

**Em aberto (perguntar quando chegar o passo):**
- Distribuição no iOS: sem loja, o iPhone só instala com conta Apple Developer (TestFlight ou ad hoc) ou
  com conta gratuita, que expira em 7 dias. Qual caminho?
- Distribuição para amigos e família no Android: APK direto ou loja?
- Backup: exportar e importar marcações, recorrentes e orçamentos num arquivo, para trocar de celular?
- Sync em segundo plano na v1.1?

## 8. Prompt sugerido para a próxima sessão

> Leia `plans/plano-app-mobile.md` e comece pelo passo 0. Siga o fluxo issue → commit → PR, em português,
> sem dados reais no repositório.
