# Brainstorm: v2 — App no celular + correção de categorias

> **Status: abandonado em 2026-11-30.** Substituído por `brainstorm_planilha-google-sheets.md` (planilha Google Sheets + Apps Script, sem back-end e sem app).

**Data:** 2026-11-30

---

## Core

### O que estamos construindo?
Levar a v1 (previsão de gastos do próximo mês + métricas) para o **celular**, com um back-end na nuvem gratuita, e permitir **corrigir as categorias** das transações, com o app aprendendo com as correções.

Além disso, **compartilhar com amigos e família**: cada pessoa cria a própria conta no Meu Pluggy/Dashboard da Pluggy e informa o próprio client ID e secret no app; o back-end é compartilhado (uma instância só, por ora).

**Tipo de projeto:** projeto pessoal, compartilhado com amigos e família

### Funcionalidades do MVP (v2)
- **API REST** (FastAPI) sobre o mesmo banco/lógica da v1: previsão, métricas, transações, categorias, salário, sync.
- **Multiusuário leve:** cadastro e login (senha com hash + JWT), rate limit no login; todos os dados (contas, transações, regras, salário) isolados por `user_id`.
- **Credenciais da Pluggy por usuário:** cada um cadastra o client ID e o secret no app; o secret fica **criptografado** no banco (chave no `.env` do servidor) e nunca volta para o app.
- **Onboarding:** um guia curto, dentro do app, de como criar a conta na Pluggy e gerar as credenciais; os itens (bancos) são descobertos automaticamente pela API.
- **App Flutter** (Riverpod + dio + fl_chart):
  - Dashboard: previsão do mês que vem, sobra, gasto por categoria;
  - Transações: lista com filtros e busca;
  - Editar a categoria de uma transação → "criar regra para transações parecidas?";
  - Configurações: salário, status do sync, "sincronizar agora".
- **Categorização em camadas:** manual (nunca sobrescrita) > regras > categoria da Pluggy.
- **Deploy** numa VM Oracle Cloud Always Free: Docker Compose (api + Postgres ou SQLite), HTTPS com Caddy, sync agendado algumas vezes por dia, backup diário do banco.

### Verificação: sucesso e prova
- **Sucesso:** um amigo cria a conta, cola as credenciais da Pluggy e vê os próprios dados sem ver os de mais ninguém; no celular, fora de casa, abro o app, vejo a previsão e a sobra atualizadas e corrijo a categoria de uma transação; a correção persiste e a regra criada se aplica às próximas transações.
- **Como verificar:** app instalado no celular falando com a API via HTTPS na VM; o sync agendado rodando sozinho por alguns dias; testes da API com mock da Pluggy (`respx`).

---

## Opcionais

### Fora do escopo (v2)
- Orçamentos por categoria e alertas (FCM), categorização por LLM, perguntas em linguagem natural, detecção automática do salário, importador OFX/CSV, abertura ao público geral.

### Ideias futuras (v3+)
- Orçamento por categoria com alertas de 80%/100%.
- Detecção automática da renda.
- Aviso de consentimento do Open Finance perto de expirar.
- Importador OFX/CSV como plano B à Pluggy.

### Stack
- Back-end: Python 3.12 + FastAPI + SQLAlchemy 2 + Alembic
- App: Flutter (já instalado na máquina)
- Banco: SQLite ou Postgres (a decidir)
- Hospedagem: Oracle Cloud Always Free (VM) + Docker Compose + Caddy
- Auth: JWT, multiusuário simples (amigos e família)

### Outros requisitos de engenharia
- API exposta na internet → HTTPS obrigatório, segredos só no `.env` da VM, nada de dados no repositório.
- O plano gratuito do Meu Pluggy é **para uso pessoal**: cada pessoa usa as **próprias** credenciais. Vale reler os termos da Pluggy antes de compartilhar.
- Escopo de segurança proporcional ("só amigos e família"): isolamento por usuário, secrets criptografados, HTTPS e backup. Sem compliance formal.
- Reaproveitar a lógica de previsão/métricas da v1 (sem reescrever).

### Contexto existente
- `plans/brainstorm_v1-previsao-gastos.md`: a v1 que a v2 estende.
- `plano-app-financas-openfinance.md`: Fases 3, 4 e 6 cobrem API, Flutter e deploy.

### O que o agente deve perguntar
- **Consultar antes:** criar recursos na Oracle Cloud, abrir portas/expor serviços, domínio pago, apagar dados.

### Perguntas em aberto e próximo passo
- **Em aberto:** como distribuir o app para os amigos (APK direto? Flutter web?); como cada pessoa faz o setup da Pluggy (o passo a passo da Fase 0 não é trivial para quem não é dev). Só Android ou também web/iOS? SQLite basta na VM ou migrar para Postgres? Domínio próprio ou DuckDNS para o HTTPS? A Oracle tem capacidade disponível na região (as VMs ARM costumam esgotar)?
- **Próximo passo:** escrever uma spec (`create-spec`) depois que a v1 estiver validada com os dados reais.
