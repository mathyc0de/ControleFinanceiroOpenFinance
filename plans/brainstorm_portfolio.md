# Brainstorm: repositório como portfólio do app

**Data:** 2026-12-07

---

## Core

### O que vamos construir?
Transformar o repositório num portfólio do app Flutter (Android e iOS) de controle financeiro via Open
Finance (Pluggy). O público é quem quer **usar o app** (instalar e configurar) e o **dev técnico** que
avalia o código. A planilha do Google Sheets e a v1 em Python saem: eram protótipos, e o histórico do git
guarda os dois.

**Tipo de projeto:** projeto pessoal / portfólio.

### Escopo (v1 do portfólio)

- **Remover** a planilha (`sheets/`), a v1 em Python (`finance/`, `app.py`, `tests/`, `requirements.txt`,
  `.env.example`) e os planos que só tratam da planilha ou da v1.
- **Reorganizar** as pastas: o app vai para o centro do repositório; documentação em `docs/`.
- **README** reescrito: o que o app faz, como instalar pelo APK dos Releases do GitHub, como compilar a
  partir do código, arquitetura e testes. Prints ou GIF entram **depois** do polimento da interface.
- **Subagentes** em três frentes sobre o que já existe (passos 0 a 9 do plano):
  1. polir a interface;
  2. caçar bugs (principalmente nas regras de domínio e no sync);
  3. refatorar a arquitetura.

### Verificação: sucesso e prova

- **Sucesso:** quem abre o repo entende o que o app faz, consegue instalar o APK ou compilar, e um dev
  encontra código organizado, testado e com a arquitetura explicada.
- **Como verificar:**
  - o repo só tem o app e a documentação dele;
  - `flutter analyze` sem problemas e `flutter test` verde;
  - o CI (`.github/workflows/app.yml`) aponta para os caminhos novos;
  - os bugs encontrados têm teste de regressão e estão corrigidos;
  - o README cobre uso, build e arquitetura, com prints.

---

## Fora do escopo

- **Features novas.** Ficam fora o orçamento (#27), as assinaturas sugeridas (#28) e as faturas futuras
  (#29). As issues estão fechadas no GitHub, mas não foram implementadas; ficam como roadmap.
- Publicação em loja (Play Store/App Store).

## Requisitos de engenharia

- Repositório público: nenhum dado real (transações, nomes, credenciais) em código, testes, prints ou docs.
- Commits locais e em português; push, PR e criação do Release ficam com o usuário.

## Perguntas em aberto e próximo passo

- **Tabela `BudgetLimits` órfã** (orçamento não implementado): proposta é remover do esquema do banco.
- **Issues #27 a #30**, fechadas sem implementação: reabrir ou rotular como roadmap (o usuário decide).
- **Assinatura do APK do Release:** chave e criação do Release ficam com o usuário.
- **Prints:** precisam de dados fictícios (modo demo ou banco semeado), nunca dados reais.
- **Próximo passo:** executar. Primeiro a limpeza e a reorganização, depois os subagentes nas três
  frentes, depois o README com prints.
- **Resultado (2026-12-07):** executado. Limpeza (8d00d78), 13 correções de bug, 14 commits de refactor, 14 de polimento da interface com modo demo e prints, e README novo.
