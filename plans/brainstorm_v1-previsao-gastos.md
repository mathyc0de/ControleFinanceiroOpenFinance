# Brainstorm: v1 — Previsão de gastos do próximo mês

**Data:** 2026-11-30

---

## Core

### O que estamos construindo?
Um app pessoal que importa as transações das minhas contas e cartões via Open Finance (Meu Pluggy) e responde à pergunta principal: **quanto vou gastar no mês que vem e quanto dinheiro me resta**. Métricas de onde gastei vêm em segundo plano.

**Tipo de projeto:** projeto pessoal / MVP

### Funcionalidades do MVP
- **Sync** Pluggy → SQLite local (contas, cartões, transações), idempotente (upsert pelo id da Pluggy), com backfill do histórico disponível.
- **Salário fixo informado manualmente** (configurável no dashboard).
- **Previsão do próximo mês:**
  - fatura do cartão em aberto / próxima fatura;
  - parcelas futuras de compras parceladas;
  - gastos recorrentes detectados (assinaturas, contas mensais: mesmo estabelecimento, valor parecido, meses seguidos);
  - **sobra = salário − gastos previstos**.
- **Métricas:** gasto por categoria no mês (categoria da Pluggy), comparação com o mês anterior, maiores estabelecimentos.
- Pagamento de fatura e transferências entre contas próprias **excluídos** dos gastos (evitar dupla contagem).
- Dashboard web em **Streamlit**.

### Verificação: sucesso e prova
- **Sucesso:** abro o dashboard e vejo quanto vai sair no mês que vem, quanto sobra do salário e onde gastei este mês.
- **Como verificar:** rodar o sync com as credenciais reais do `.env`; o dashboard abre e os totais batem com os dados brutos da API (conferência manual de parcelas e recorrentes).

---

## Opcionais

### Fora do escopo (v1)
- App Flutter, login/JWT, orçamentos por categoria, alertas/notificações, categorização por LLM, regras de categorização customizadas, deploy/hospedagem, detecção automática do salário.

### Ideias futuras
- Detecção automática da renda (hoje é manual; o desenho deve permitir trocar a fonte depois).
- Ver `plans/brainstorm_v2-*.md`.

### Stack
- Linguagem: Python 3.12
- Dados: SQLite (SQLAlchemy)
- UI: Streamlit
- Fonte: API Pluggy (conector Meu Pluggy), cliente `httpx`
- Já configurado: `PLUGGY_CLIENT_ID` e `PLUGGY_SECRET` no `.env`

### Outros requisitos de engenharia
- Segredos só no `.env` (fora do git); nunca logar token nem `raw_json` completo.
- Meu Pluggy não aceita refresh forçado: o sync só lê o que já foi atualizado.
- Prazo: construção autônoma até perto das 15h de 2026-11-30.

### Contexto existente
- `plano-app-financas-openfinance.md`: plano completo de 6 a 8 semanas; esta v1 é o "MVP rápido" da seção 7.

### O que o agente deve perguntar
- **Consultar antes:** serviços pagos, exposição pública, apagar dados.

### Perguntas em aberto e próximo passo
- **Em aberto:** quais `itemId` existem (descobrir pela API); como a Pluggy expõe as parcelas (`creditCardMetadata`?) e as faturas (`/bills`?); convenção de sinais em cartão × conta corrente.
- **Próximo passo:** construir (autonomia total até ~15h), depois do brainstorm da v2.
