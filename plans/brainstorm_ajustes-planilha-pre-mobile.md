# Brainstorm: ajustes na planilha antes do porte para mobile

**Data:** 2026-12-01

---

## Core

### O que estamos construindo?
Uma rodada de correções e de mudanças de funcionalidade na planilha do Google Sheets. A planilha serve de
**protótipo e especificação viva** do produto: primeiro fechamos o que entra e o que sai, depois portamos a
versão final para um app **Flutter** sem back-end. O modelo continua o mesmo: cada pessoa usa as próprias
credenciais da Pluggy, e o app chama `api.pluggy.ai` direto do celular.

**Tipo de projeto:** projeto pessoal (planilha-modelo distribuída por cópia)

### Funcionalidades do MVP

**Bugs**
1. **Compras em moeda estrangeira aparecem com o valor na moeda original.** Exemplo: uma assinatura de US$ 20
   aparece como R$ 20,00 em vez do valor convertido em reais. Suspeita: o código usa `amount`, que vem na moeda
   original, e ignora `amountInAccountCurrency`. Correção: usar o valor na moeda da conta quando ele existir.
2. **Às vezes os dados de uma das contas não chegam à planilha.** Hoje um banco inteiro está sem dados.
   Investigar pelo log de sync e pelo status do item no Meu Pluggy. Corrigir a causa e, quando a falha vier de
   fora (consentimento vencido, item com erro), mostrar claramente o motivo, em vez de deixar o banco sumir
   calado.

**Remover**
3. As abas **Previsão** e **Transações** saem da vista.
   - O **salário** e o **"Resta no mês"** vão para a aba **Faturas**.
   - Os dados importados e as marcações continuam guardados numa aba oculta, porque o sync e as caixas
     dependem deles.

**Mudar**
4. A caixa **"É de outra pessoa?"** vira **"Não contar"**: só tira a linha do cálculo, sem a ideia de
   reembolso. Numa parcela, continua marcando a compra inteira, com todas as parcelas.

**Adicionar**
5. **Cobranças recorrentes**
   - Marcar uma cobrança existente como recorrente, ou criar uma à mão com **nome, valor e cartão**.
   - A recorrente aparece como item previsto na **próxima fatura** daquele cartão.
   - Quando a cobrança real chega na fatura, ela substitui a prevista, sem contar duas vezes. O casamento usa
     o mesmo cartão, uma descrição parecida e o mesmo ciclo.

### Verificação: sucesso e prova
- **Como fica quando der certo:**
  - Compras em dólar mostram o valor em reais.
  - Todos os bancos configurados trazem dados, ou a planilha diz por que um deles não trouxe.
  - Previsão e Transações não aparecem mais.
  - Salário e "Resta no mês" estão na aba Faturas.
  - "Não contar" tira a linha do total.
  - Uma recorrente aparece na próxima fatura e some quando a cobrança real chega.
- **Como verificar:**
  - `npm test` em `sheets/`, com casos sintéticos novos: transação em moeda estrangeira, item com erro,
    recorrente prevista × real.
  - Conferência manual na planilha pessoal, com os dados reais. Essa conferência fica fora do repositório.

---

## Fora do escopo
- **Desempenho** (caixas e "Atualizar dados" lentos). Não mexer nisso na planilha: vai ser resolvido no app
  mobile.
- O app Flutter em si.

## Contexto existente
- `sheets/`: a planilha atual (Apps Script).
- `sheets/src/Analytics.js`: `normalizePluggyTx` e a lógica pura. Ponto do bug 1.
- `sheets/src/Main.js`: laço do sync por item e conta. Ponto do bug 2.
- `plans/brainstorm_planilha-google-sheets.md` e `plans/brainstorm_v2-app-celular.md`: histórico.

## Perguntas em aberto e próximo passo
- **Perguntas em aberto:**
  - Como editar ou apagar uma recorrente criada à mão. Hipótese: uma lista simples na aba Faturas.
  - O que fazer quando o valor real vier diferente do previsto (variação de câmbio). Hipótese: vale o real e a
    prevista some.
  - Se o Resumo continua do jeito que está. Hipótese: sim.
- **Próximo passo:** uma issue por item acima, implementadas por PR, começando pelos dois bugs.
