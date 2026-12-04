# Brainstorm: Planilha-modelo no Google Sheets (substitui a v2)

**Data:** 2026-11-30

> Substitui `brainstorm_v2-app-celular.md` (app Flutter + back-end compartilhado), que foi abandonado.
>
> **Atualizações (2026-11-30):** aba *Recorrentes* removida, e a estimativa da conta passou a usar a média de
> todos os gastos da conta. A *Previsão* ganhou o **mês atual** ("Resta no mês") e a lista **Gastos do mês**,
> com a caixa "É de outra pessoa?" (#8 e #9).

---

## Core

### O que estamos construindo?
Uma **planilha-modelo do Google Sheets com Apps Script**, sem servidor e sem app: cada pessoa faz uma
cópia, informa as **próprias** credenciais da Pluggy (client ID, secret e itemId do Meu Pluggy) e a
planilha passa a importar sozinha as transações via Open Finance, mostrando **quanto vai gastar no mês
que vem e quanto sobra do salário**, além de métricas de onde gastou.

Para muitos usuários (amigos, família e quem mais receber o link), sem custo de hospedagem e sem
que ninguém além da própria pessoa guarde as credenciais dela.

**Tipo de projeto:** projeto pessoal distribuído como modelo ("Fazer uma cópia")

### Funcionalidades do MVP
- **Menu "💸 Finanças"**: Configurar credenciais, Sincronizar agora, Atualização automática, Recalcular.
- **Configuração** num diálogo: client ID, secret e itemId, com "Testar conexão". Credenciais ficam nas
  *User Properties* do script da cópia; nunca em células.
- **Sync** Pluggy → aba Transações (`/v2/transactions` com cursor + `/bills`), idempotente:
  preserva edições do usuário e o histórico antigo; remove pendentes que sumiram da origem.
- **Atualização automática** por gatilho de tempo (2x por dia).
- **Abas:**
  - *Como começar*: passo a passo da Pluggy (contas, aplicação, itemId) e da autorização do script.
  - *Previsão*: mês (próximos 6), salário digitado, liga/desliga das estimativas; fatura já lançada
    + compras que ainda vão entrar + recorrentes da conta + outros gastos da conta; **sobra**.
  - *Resumo*: gasto por categoria × mês anterior, maiores favorecidos, gastos × entradas em 12 meses,
    com gráficos.
  - *Transações*: todas as transações, com coluna **"Minha categoria"** editável (nunca sobrescrita
    pelo sync); a categoria especial "Transferência interna" tira a transação dos gastos.
  - *Recorrentes*: débitos recorrentes detectados, com caixa "Ignorar" para falsos positivos.
- Recalcular automaticamente (onEdit) ao mudar mês, salário, opções, ignorados ou categorias.

### Verificação: sucesso e prova
- **Sucesso:** uma cópia nova da planilha, configurada com as credenciais reais, mostra os mesmos
  números da v1 em Python (mesma fatura lançada, estimativas e sobra, centavo a centavo).
- **Como verificar:**
  - testes em Node da lógica portada (mesmos casos dos testes Python);
  - teste de paridade JS × Python nos dados reais (fora do repositório);
  - E2E: abrir a planilha → Configurar → Sincronizar → conferir as abas (leitura via conector do Sheets).

---

## Opcionais

### Fora do escopo
- App Flutter, back-end/servidor, multiusuário centralizado, LLM, alertas por e-mail/push,
  orçamento por categoria, publicação como Add-on verificado no Marketplace.

### Ideias futuras
- Orçamento por categoria com formatação condicional.
- Alertas por e-mail (MailApp) quando a previsão passar do salário.
- Detecção automática do salário.
- Publicar como Add-on (evita a tela de "app não verificado"; exige verificação do Google).

### Stack
- Google Apps Script (V8) ligado à planilha, código versionado no repo (`sheets/`) e enviado com `clasp`.
- Testes: Node (`node --test`) carregando a lógica pura.
- A v1 em Python (`finance/`, `app.py`) fica como referência para conferência de paridade.

### Outros requisitos de engenharia
- Escopos mínimos do OAuth (`spreadsheets.currentonly`, `script.external_request`,
  `script.scriptapp`, `script.container.ui`).
- Nunca logar o secret nem a apiKey; a planilha-modelo distribuída não pode conter dados de ninguém.
- Repositório público: nenhum dado real, ID de planilha pessoal ou credencial no git.
- Cotas do Apps Script (6 min por execução, UrlFetch diário) folgadas para o volume de uma pessoa.

### Existing Context
- `finance/analytics.py` e `tests/test_analytics.py` (PR #1): lógica e casos de teste a portar.

### O que o agente deve perguntar
- **Consultar antes:** compartilhar a planilha/torná-la pública, apagar dados, serviços pagos.

### Perguntas em aberto e próximo passo
- **Em aberto:** como distribuir o modelo (link `/copy` de uma planilha "limpa"); a tela de "app não
  verificado" na primeira autorização é aceitável para os usuários; manter ou remover a v1 em Python
  depois da paridade.
- **Próximo passo:** issues → implementação autônoma.
