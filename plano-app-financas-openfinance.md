# Plano de Implementação: App Pessoal de Controle de Gastos com Open Finance

> **Objetivo:** um app pessoal que importa automaticamente as transações das suas contas e cartões via Open Finance (através do **Meu Pluggy**, gratuito para uso pessoal), categoriza os gastos e mostra orçamento, relatórios e alertas.
>
> **Custo-alvo:** R$ 0/mês (opcional: alguns centavos de LLM para categorização).
>
> **Prazo estimado:** de 6 a 8 semanas em ritmo de meio período (fins de semana e noites).

---

## 1. Arquitetura

```
┌──────────────┐  consentimento  ┌──────────────┐   API REST    ┌──────────────────┐
│ Bancos (OF)  │ ──────────────► │  Meu Pluggy  │ ◄──────────── │  Back-end        │
└──────────────┘  sync diário    │  (Pluggy)    │  apiKey       │  FastAPI + job   │
                                 └──────────────┘               │  de sincronização│
                                                                └────────┬─────────┘
                                                                         │ SQL
                                                                ┌────────▼─────────┐
                                                                │  PostgreSQL      │
                                                                │  (ou SQLite)     │
                                                                └────────┬─────────┘
                                                                         │ REST + JWT
                                                                ┌────────▼─────────┐
                                                                │  App Flutter     │
                                                                │  (Android/Web)   │
                                                                └──────────────────┘
```

**Princípios**

- O `client_secret` da Pluggy fica **só no back-end**. O app nunca fala direto com a Pluggy.
- O banco local é a **fonte da verdade** do app: guarda transações, categorias editadas e regras. A Pluggy é só a origem dos dados brutos.
- A sincronização é **idempotente**: rodar duas vezes não duplica nada (upsert pelo `id` da transação na Pluggy).

## 2. Stack

| Camada | Escolha | Por quê |
|---|---|---|
| Back-end | Python 3.12 + FastAPI + SQLAlchemy 2 + Alembic | Você já domina FastAPI; migrations versionadas |
| Agendamento | APScheduler (dentro do processo) ou cron | Sync diário + sync manual sob demanda |
| Cliente HTTP | `httpx` (async) + `tenacity` (retry) | Paginação e tolerância a falhas |
| Banco | PostgreSQL (produção) / SQLite (dev) | Free tier em vários lugares; SQLite basta no começo |
| App | Flutter + Riverpod + `dio` + `fl_chart` | Stack que você já usa |
| Auth do app | JWT simples (usuário único) | É um app pessoal: login com senha/hash e token já resolve |
| Categorização | Regras + categoria da Pluggy + LLM como fallback | Barato e cada vez mais preciso com o uso |
| Notificações | Firebase Cloud Messaging (opcional) | Alertas de orçamento |
| Deploy | Docker Compose | Roda igual no notebook, numa VM grátis ou num servidor caseiro |

## 3. Fases

### Fase 0: Setup da Pluggy (1 dia)

- [ ] Criar a conta no **Meu Pluggy** e conectar todos os bancos e cartões (fluxo de consentimento do Open Finance).
- [ ] Criar a conta no **Dashboard da Pluggy** (desenvolvedor).
- [ ] Em *Customization*, adicionar o conector **MeuPluggy** à lista de conectores. Isso precisa ser feito **antes** de criar a aplicação.
- [ ] Criar uma **Development Application** e guardar o `client_id` e o `client_secret`.
- [ ] Pela aplicação Demo, autorizar a conta Meu Pluggy (OAuth). Isso gera **um item por banco**.
- [ ] Anotar os `itemId` gerados.
- [ ] Testar no Postman/HTTPie: autenticar → listar contas → listar transações.

**Entrega:** um JSON com as suas transações reais vindo da API.

### Fase 1: Cliente Pluggy e sincronização (1 semana)

- [ ] Esqueleto do projeto: `app/` (FastAPI), `app/pluggy/` (cliente), `app/sync/`, `app/models/`, `alembic/`.
- [ ] Configuração via `.env` com `pydantic-settings`: `PLUGGY_CLIENT_ID`, `PLUGGY_CLIENT_SECRET`, `PLUGGY_ITEM_IDS`, `DATABASE_URL`.
- [ ] **Cliente Pluggy**:
  - autenticação com `POST /auth` → `apiKey`, com **cache em memória** e renovação antes de expirar;
  - `GET /items/{id}`: status do item e data da última atualização;
  - `GET /accounts?itemId=`: contas correntes, poupança e cartões;
  - `GET /transactions?accountId=&from=&to=`: transações **paginadas** (percorrer todas as páginas);
  - retry com backoff exponencial em 429/5xx.
- [ ] **Job de sync**:
  1. para cada item, ler o status (ignorar se estiver com erro e registrar log);
  2. fazer upsert das contas;
  3. buscar as transações numa janela móvel (ex.: últimos 30 dias), porque transações pendentes podem mudar valor ou descrição;
  4. fazer upsert pelo `pluggy_id` **sem sobrescrever** a categoria que você editou manualmente;
  5. gravar um registro em `sync_runs` (início, fim, quantidade de transações, erros).
- [ ] Carga inicial: um backfill com o máximo de histórico disponível (normalmente 12 meses).
- [ ] Endpoint `POST /sync`, protegido, para disparar manualmente.

> ⚠️ **Limitação do Meu Pluggy:** os itens são sincronizados **diariamente pelo próprio Meu Pluggy**, e a API recusa um refresh forçado (erro 400). O seu job só **lê** o que já foi atualizado. Agende-o para rodar algumas vezes por dia.

**Entrega:** um banco local populado e atualizado automaticamente.

### Fase 2: Modelo de dados e categorização (1 semana)

**Tabelas principais**

| Tabela | Campos-chave |
|---|---|
| `accounts` | `id`, `pluggy_id`, `item_id`, `name`, `type` (BANK/CREDIT), `subtype`, `balance`, `currency` |
| `transactions` | `id`, `pluggy_id` (unique), `account_id`, `date`, `description`, `amount`, `type` (DEBIT/CREDIT), `status` (POSTED/PENDING), `pluggy_category`, `category_id`, `category_source` (pluggy/rule/llm/manual), `is_internal_transfer`, `raw_json` |
| `categories` | `id`, `name`, `parent_id`, `icon`, `color`, `is_expense` |
| `rules` | `id`, `pattern` (regex/contains), `field`, `category_id`, `priority` |
| `budgets` | `id`, `category_id`, `month`, `limit_amount` |
| `sync_runs` | `id`, `started_at`, `finished_at`, `status`, `stats_json`, `error` |

**Pipeline de categorização**, em ordem de prioridade:

1. **Manual**: a categoria que você definiu nunca é sobrescrita.
2. **Regras**: padrões na descrição (ex.: `UBER` → Transporte, `IFOOD` → Alimentação).
3. **Mapeamento da categoria da Pluggy**: a Pluggy já devolve uma categoria; mapeie-a para as suas.
4. **LLM** (opcional): só para o que sobrou, em lote, com uma saída JSON restrita à sua lista de categorias.
5. **Aprendizado**: quando você corrige uma categoria, o app oferece "criar regra para transações parecidas?".

**Armadilhas para tratar já nesta fase**

- [ ] **Dupla contagem de cartão:** a compra aparece no cartão **e** o pagamento da fatura aparece na conta corrente. Marque o pagamento da fatura como `is_internal_transfer` e exclua-o dos relatórios de gasto.
- [ ] **Transferências entre contas próprias** (Pix de uma conta sua para outra): mesma lógica. Detecte valor igual e sinal oposto em contas suas na mesma data (±1 dia).
- [ ] **Convenção de sinais:** confira como `amount` e `type` vêm em conta corrente e em cartão de crédito, e normalize (ex.: gasto sempre negativo).
- [ ] **Parcelamentos:** guarde as informações de parcela quando vierem, para projetar as faturas futuras.

**Entrega:** transações categorizadas, com uma taxa de "não categorizadas" abaixo de 10%.

### Fase 3: API REST (3 a 4 dias)

| Método | Rota | Descrição |
|---|---|---|
| POST | `/auth/login` | Retorna o JWT (usuário único, senha com hash bcrypt/argon2) |
| GET | `/accounts` | Contas e saldos |
| GET | `/transactions` | Filtros: período, conta, categoria, busca textual; paginação |
| PATCH | `/transactions/{id}` | Editar categoria ou nota, marcar como transferência interna |
| GET/POST/PATCH/DELETE | `/categories` | CRUD de categorias |
| GET/POST/DELETE | `/rules` | CRUD de regras, mais `POST /rules/apply` para reprocessar |
| GET/PUT | `/budgets?month=` | Orçamento do mês por categoria |
| GET | `/reports/summary?month=` | Totais por categoria, entradas × saídas, comparação com o mês anterior |
| GET | `/reports/timeseries` | Gasto mensal por categoria (gráficos) |
| POST | `/sync` | Sincronização manual |
| GET | `/sync/status` | Última sincronização e status dos itens/consentimentos |

- [ ] Testes com `pytest` e um mock da Pluggy (`respx`), usando um fixture JSON com as suas transações anonimizadas.

### Fase 4: App Flutter (2 semanas)

**Telas**

1. **Login**: o token fica no `flutter_secure_storage`.
2. **Dashboard**: saldo consolidado, gasto do mês × orçamento, gráfico de pizza por categoria e os últimos lançamentos.
3. **Transações**: lista com filtros e busca; tocar abre os detalhes e permite editar a categoria.
4. **Categorias e regras**: gerenciar a árvore de categorias e as regras automáticas.
5. **Orçamento**: limites por categoria com barra de progresso.
6. **Relatórios**: evolução mensal (`fl_chart`) e comparação entre meses.
7. **Configurações**: status da sincronização, botão "sincronizar agora" e aviso de consentimento perto de expirar.

- [ ] Arquitetura: Riverpod para estado, `dio` com interceptor do JWT, modelos com `freezed` + `json_serializable`.
- [ ] Cache offline leve (opcional): `drift` ou `hive` para abrir o app sem rede.

**Entrega:** um app usável no dia a dia.

### Fase 5: Orçamento, alertas e insights (1 semana)

- [ ] Alerta ao atingir 80% e 100% do orçamento de uma categoria (FCM ou e-mail).
- [ ] Resumo semanal: quanto gastou e quais as categorias que mais cresceram.
- [ ] Projeção da fatura do cartão (compras do ciclo + parcelas futuras).
- [ ] Detecção de assinaturas recorrentes (mesmo estabelecimento e valor parecido todo mês).
- [ ] (Opcional) Perguntas em linguagem natural sobre os gastos com um LLM, usando consultas SQL restritas a leitura.

### Fase 6: Deploy e operação (2 a 3 dias)

- [ ] `Dockerfile` + `docker-compose.yml` (api + postgres).
- [ ] Opções de hospedagem gratuita:
  - **casa:** o próprio notebook ou um mini-PC com **Tailscale**, para acessar do celular sem expor portas;
  - **nuvem:** uma VM em free tier (ex.: Oracle Cloud Always Free) ou Postgres gerenciado gratuito (ex.: Supabase/Neon) + API num serviço com free tier.
- [ ] HTTPS obrigatório se a API ficar exposta (Caddy faz isso automaticamente).
- [ ] **Backup diário** do banco (`pg_dump` criptografado e enviado para o Google Drive ou outro armazenamento).
- [ ] Logs estruturados e um alerta se o sync falhar dois dias seguidos.

## 4. Segurança

- `client_secret`, a senha e o segredo do JWT ficam no `.env`, **fora do git** (`.gitignore` + `.env.example`).
- O repositório deve ser **privado**, ou público sem nenhum dado ou credencial.
- Nunca logar o `raw_json` completo nem o token da Pluggy.
- Rate limit no `/auth/login` (ex.: `slowapi`).
- Se usar um LLM para categorizar, envie **só a descrição e o valor**, nunca nome, CPF ou saldo.
- Lembre que o plano gratuito é para **uso pessoal**. Abrir o app para terceiros exige um plano comercial.

## 5. Riscos e mitigação

| Risco | Impacto | Mitigação |
|---|---|---|
| Consentimento do Open Finance expira (prazo definido na autorização, até 12 meses) | O sync para | Mostrar a data de expiração no app e alertar 15 dias antes |
| Meu Pluggy muda de termos ou deixa de ser gratuito | Fonte de dados perdida | Camada `DataSource` abstrata; ter um **importador OFX/CSV** como plano B |
| Banco não disponível no Meu Pluggy | Dados incompletos | Importador OFX/CSV para esse banco |
| Transações pendentes mudam ou somem | Valores errados | Janela móvel de re-sync e reconciliação por `pluggy_id` e status |
| Dupla contagem (fatura/transferências) | Relatório inflado | Detecção de transferência interna (Fase 2) |
| Mudança na API da Pluggy | Sync quebra | Testes com fixtures, versão fixa do contrato e alerta de falha |

## 6. Custos

| Item | Custo mensal |
|---|---|
| Meu Pluggy (dados) | R$ 0 |
| Hospedagem (casa ou free tier) | R$ 0 |
| Banco de dados | R$ 0 |
| Domínio (opcional) | cerca de R$ 40/ano |
| LLM para categorização (opcional) | centavos |
| **Total** | **≈ R$ 0** |

## 7. Cronograma resumido

| Semana | Entregas |
|---|---|
| 1 | Fase 0 + início da Fase 1 (cliente Pluggy funcionando) |
| 2 | Sync completo + backfill |
| 3 | Modelo de dados, categorização, transferências internas |
| 4 | API REST + testes |
| 5–6 | App Flutter (dashboard, transações, orçamento) |
| 7 | Alertas, relatórios e insights |
| 8 | Deploy, backup, polimento |

**MVP rápido (cerca de 2 semanas):** Fases 0 e 1 e as regras básicas da Fase 2, com o dashboard em **Streamlit** ou numa página web simples no lugar do Flutter. Assim você valida os dados reais antes de investir no app.

## 8. Próximos passos imediatos

1. Criar as contas no Meu Pluggy e no Dashboard e conectar os bancos.
2. Fazer a primeira chamada de API e salvar um JSON de exemplo das transações.
3. Analisar esse JSON (sinais, categorias da Pluggy, como aparecem os pagamentos de fatura) **antes** de fechar o modelo de dados.
4. Criar o repositório privado com o esqueleto FastAPI + Alembic.

> 📌 Antes de codar o cliente, confira os nomes exatos dos endpoints, os parâmetros de paginação e a validade do `apiKey` na referência oficial: <https://docs.pluggy.ai/reference>
