"""Classificação, previsão do próximo mês e métricas. Funções puras sobre DataFrames.

Convenções:
- `spend` > 0 é dinheiro saindo (gasto); estornos no cartão entram como `spend` negativo.
- Na conta corrente a Pluggy manda débito negativo; no cartão, compra positiva.
- Movimentações internas (pagamento de fatura, Pix para si mesmo, aplicações) não
  são gasto: contá-las duplicaria a fatura do cartão.
"""

from __future__ import annotations

import sqlite3
from dataclasses import dataclass, field
from datetime import date

import pandas as pd

TZ = "America/Sao_Paulo"

INTERNAL_CATEGORIES = {
    "Credit card payment", "Same person transfer", "Transfer - Internal",
    "Investments", "Proceeds interests and dividends", "Fixed income",
}
INTERNAL_PREFIXES = ("Pagamento de fatura", "Pagamento recebido", "Aplicação", "Resgate")

CATEGORY_PT = {
    "Groceries": "Supermercado", "Eating out": "Restaurantes", "Food and drinks": "Alimentação",
    "Services": "Serviços", "Gas stations": "Combustível", "Vehicle maintenance": "Manutenção do carro",
    "Shopping": "Compras", "Online shopping": "Compras online", "Leisure": "Lazer",
    "Tax on financial operations": "IOF", "Transfers": "Transferências",
    "Transfer - PIX": "Pix", "Electronics": "Eletrônicos", "Clothing": "Roupas",
    "Wellness and fitness": "Bem-estar", "Gyms and fitness centers": "Academia",
    "Digital services": "Serviços digitais", "Pharmacy": "Farmácia",
    "Interests charged": "Juros", "Late payment and overdraft costs": "Multas e atraso",
    "Houseware": "Casa", "Telecommunications": "Telecom", "Mobile": "Celular",
    "Bank fees": "Tarifas bancárias", "Pet supplies and vet": "Pet",
    "Taxi and ride-hailing": "Transporte por app", "Parking": "Estacionamento",
    "Loans and financing": "Empréstimos", "Electricity": "Energia", "Travel": "Viagem",
    "Gambling": "Apostas", "Automotive": "Automotivo", "Cashback": "Cashback",
    "Health": "Saúde", "Education": "Educação", "Rent": "Aluguel", "Water": "Água",
    "Streaming": "Streaming", "Insurance": "Seguros", "Salary": "Salário",
}


def pt(category: str | None) -> str:
    if not category:
        return "Sem categoria"
    return CATEGORY_PT.get(category, category)


# --------------------------------------------------------------------------- carga


def load_transactions(conn: sqlite3.Connection, user_id: int = 1) -> pd.DataFrame:
    df = pd.read_sql_query(
        """SELECT t.id, t.account_id, a.type AS account_type, a.name AS account_name,
                  t.date, t.description, t.amount, t.status,
                  COALESCE(t.user_category, t.pluggy_category) AS category,
                  t.payment_type, t.installment_number, t.total_installments,
                  t.bill_month, t.counterparty
           FROM transactions t JOIN accounts a ON a.id = t.account_id
           WHERE t.user_id = ?""", conn, params=(user_id,))
    return classify(df)


def classify(df: pd.DataFrame) -> pd.DataFrame:
    df = df.copy()
    ts = pd.to_datetime(df["date"], utc=True)
    df["local_date"] = ts.dt.tz_convert(TZ).dt.date
    df["month"] = ts.dt.tz_convert(TZ).dt.strftime("%Y-%m")
    desc = df["description"].fillna("")
    internal = df["category"].isin(INTERNAL_CATEGORIES) | desc.str.startswith(INTERNAL_PREFIXES)
    is_card = df["account_type"].eq("CREDIT")
    df["spend"] = 0.0
    df["kind"] = "income"
    # cartão: compra (+) e estorno (−) são gasto líquido
    df.loc[is_card, "spend"] = df.loc[is_card, "amount"]
    df.loc[is_card, "kind"] = "expense"
    # conta: só débitos são gasto; créditos são entrada
    bank_debit = ~is_card & (df["amount"] < 0)
    df.loc[bank_debit, "spend"] = -df.loc[bank_debit, "amount"]
    df.loc[bank_debit, "kind"] = "expense"
    df.loc[internal, "kind"] = "internal"
    df.loc[internal, "spend"] = 0.0
    df["category_pt"] = df["category"].map(pt)
    df["counterparty"] = df["counterparty"].fillna(desc).str.strip()
    return df


def load_bills(conn: sqlite3.Connection, user_id: int = 1) -> pd.DataFrame:
    return pd.read_sql_query(
        "SELECT * FROM bills WHERE user_id=? ORDER BY due_date", conn, params=(user_id,))


# --------------------------------------------------------------------------- datas


def month_add(month: str, n: int) -> str:
    p = pd.Period(month, freq="M") + n
    return str(p)


def closing_date(bill_month: str, closing_day: int) -> date:
    """Data de fechamento da fatura que vence em `bill_month`.

    Nubank (dados reais): fecha dia 1 e vence ~dia 8 do mesmo mês. Se o dia de
    fechamento for maior que o de vencimento, a fatura fecha no mês anterior;
    usamos o padrão observado nas faturas para decidir (ver `closing_offset`).
    """
    p = pd.Period(bill_month, freq="M")
    day = min(closing_day, p.days_in_month)
    return date(p.year, p.month, day)


@dataclass
class CardCycle:
    closing_day: int = 1
    closing_offset: int = 0  # meses entre o fechamento e o vencimento (0 ou -1)

    def close(self, bill_month: str) -> date:
        return closing_date(month_add(bill_month, self.closing_offset), self.closing_day)

    def open_bill_month(self, today: date) -> str:
        """Primeira fatura que ainda não fechou."""
        m = pd.Period(today, freq="M").strftime("%Y-%m")
        m = month_add(m, -1)
        while self.close(m) <= today:
            m = month_add(m, 1)
        return m

    def remaining_fraction(self, bill_month: str, today: date) -> float:
        start, end = self.close(month_add(bill_month, -1)), self.close(bill_month)
        if today >= end:
            return 0.0
        total = (end - start).days
        left = (end - max(today, start)).days
        return max(0.0, min(1.0, left / total)) if total else 0.0


def card_cycle_from_bills(bills: pd.DataFrame) -> CardCycle:
    if bills.empty:
        return CardCycle()
    last = bills.sort_values("due_date").iloc[-1]
    close = pd.Timestamp(last["closing_date"])
    due = pd.Timestamp(last["due_date"])
    offset = (close.year - due.year) * 12 + (close.month - due.month)
    return CardCycle(closing_day=close.day, closing_offset=offset)


# --------------------------------------------------------------------------- recorrentes


def detect_recurring(df: pd.DataFrame, today: date, *, window_months: int = 6,
                     min_months: int = 3) -> pd.DataFrame:
    """Saídas da conta corrente que se repetem mês a mês (mesmo favorecido).

    Recorrente = aparece em >= `min_months` meses distintos da janela e em pelo
    menos um dos 2 meses mais recentes (para descartar o que já acabou).
    Valor esperado = mediana do total mensal com esse favorecido.
    """
    cur = pd.Period(today, freq="M")
    months = {str(cur - i) for i in range(window_months)}
    recent = {str(cur), str(cur - 1)}
    cols = ["counterparty", "months", "expected", "last_month", "category_pt", "paid_this_month"]
    exp = df[(df["kind"] == "expense") & (df["account_type"] != "CREDIT")
             & df["month"].isin(months)]
    if exp.empty:
        return pd.DataFrame(columns=cols)
    exp = exp.assign(key=exp["counterparty"].str.lower())
    monthly = exp.groupby(["key", "month"], as_index=False)["spend"].sum()
    rows = []
    for key, g in monthly.groupby("key"):
        ms = set(g["month"])
        if len(ms) >= min_months and ms & recent:
            sample = exp[exp["key"] == key].iloc[-1]
            rows.append({
                "counterparty": sample["counterparty"],
                "months": len(ms),
                "expected": round(float(g["spend"].median()), 2),
                "last_month": max(ms),
                "category_pt": sample["category_pt"],
                "paid_this_month": str(cur) in ms,
            })
    if not rows:
        return pd.DataFrame(columns=cols)
    return pd.DataFrame(rows).sort_values("expected", ascending=False, ignore_index=True)


# --------------------------------------------------------------------------- previsão


@dataclass
class ForecastLine:
    label: str
    amount: float
    detail: str = ""
    estimate: bool = False  # True = estimativa por média; False = já lançado


@dataclass
class Forecast:
    month: str
    salary: float
    lines: list[ForecastLine] = field(default_factory=list)
    installments: pd.DataFrame | None = None
    recurring: pd.DataFrame | None = None

    @property
    def total(self) -> float:
        return round(sum(l.amount for l in self.lines), 2)

    @property
    def remaining(self) -> float:
        return round(self.salary - self.total, 2)


def forecast_month(df: pd.DataFrame, bills: pd.DataFrame, target_month: str, today: date,
                   salary: float, *, include_card_estimate: bool = True,
                   include_bank_other: bool = True, excluded_recurring: set[str] | None = None,
                   avg_months: int = 3) -> Forecast:
    """Quanto vai sair em `target_month` (mês-calendário de pagamento).

    1. Fatura do cartão que vence no mês: tudo que já está lançado nela
       (compras, parcelas, estornos) — vem pronto da Pluggy em `bill_month`.
    2. Se a fatura ainda não fechou: média das compras à vista das últimas
       faturas fechadas × fração do ciclo que ainda falta.
    3. Débitos recorrentes na conta corrente (ex.: empréstimo, celular, Pix fixo).
    4. Outros gastos da conta (média dos últimos meses, sem os recorrentes).
    """
    excluded_recurring = {s.lower() for s in (excluded_recurring or set())}
    fc = Forecast(month=target_month, salary=float(salary or 0))
    card = df[(df["account_type"] == "CREDIT") & (df["kind"] == "expense")]
    cycle = card_cycle_from_bills(bills)
    open_bill = cycle.open_bill_month(today)

    # 1. já lançado na fatura
    in_bill = card[card["bill_month"] == target_month]
    committed = float(in_bill["spend"].sum())
    inst = in_bill[in_bill["payment_type"] == "INSTALLMENT"]
    fc.installments = inst[["local_date", "description", "spend", "installment_number",
                            "total_installments", "category_pt"]].sort_values(
        "spend", ascending=False, ignore_index=True)
    closed = target_month < open_bill
    fc.lines.append(ForecastLine(
        "Fatura do cartão — já lançado", round(committed, 2),
        f"fatura que vence em {target_month}"
        + (" (fechada)" if closed else f"; {len(inst)} parcelas + compras já feitas"),
    ))

    # 2. estimativa do que ainda vai entrar na fatura aberta
    if include_card_estimate and not closed:
        frac = cycle.remaining_fraction(target_month, today)
        past = [month_add(open_bill, -i) for i in range(1, avg_months + 1)]
        single = card[(card["payment_type"] != "INSTALLMENT") & card["bill_month"].isin(past)]
        avg_single = float(single.groupby("bill_month")["spend"].sum().reindex(past, fill_value=0).mean())
        if frac > 0:
            fc.lines.append(ForecastLine(
                "Fatura do cartão — compras que ainda vão entrar", round(avg_single * frac, 2),
                f"média de compras à vista das faturas {past[-1]}–{past[0]} "
                f"(R$ {avg_single:,.2f}) × {frac:.0%} do ciclo que falta", estimate=True))

    # 3. recorrentes da conta
    rec = detect_recurring(df, today)
    if not rec.empty:
        rec = rec[~rec["counterparty"].str.lower().isin(excluded_recurring)].reset_index(drop=True)
    fc.recurring = rec
    rec_total = float(rec["expected"].sum()) if not rec.empty else 0.0
    if rec_total:
        fc.lines.append(ForecastLine(
            "Débitos recorrentes na conta", round(rec_total, 2),
            f"{len(rec)} favorecidos que se repetem todo mês (valor mediano)", estimate=True))

    # 4. demais gastos da conta
    if include_bank_other:
        cur = pd.Period(today, freq="M")
        past_m = [str(cur - i) for i in range(1, avg_months + 1)]
        rec_keys = set(rec["counterparty"].str.lower()) if not rec.empty else set()
        rec_keys |= excluded_recurring
        bank = df[(df["account_type"] != "CREDIT") & (df["kind"] == "expense")
                  & df["month"].isin(past_m) & ~df["counterparty"].str.lower().isin(rec_keys)]
        avg_other = float(bank.groupby("month")["spend"].sum().reindex(past_m, fill_value=0).mean())
        if avg_other:
            fc.lines.append(ForecastLine(
                "Outros gastos na conta (Pix, débito)", round(avg_other, 2),
                f"média de {past_m[-1]} a {past_m[0]}, sem os recorrentes", estimate=True))
    return fc


def bill_check(df: pd.DataFrame, bills: pd.DataFrame) -> pd.DataFrame:
    """Confere a soma das transações por fatura contra o total oficial da fatura."""
    card = df[(df["account_type"] == "CREDIT") & (df["kind"] == "expense")]
    sums = card.groupby("bill_month")["spend"].sum()
    out = bills.assign(bill_month=bills["due_date"].str[:7])[["bill_month", "total_amount"]]
    out = out.assign(transacoes=out["bill_month"].map(sums).fillna(0).round(2))
    out["diferenca"] = (out["total_amount"] - out["transacoes"]).round(2)
    return out.sort_values("bill_month", ascending=False, ignore_index=True)


# --------------------------------------------------------------------------- métricas


def spent_until(df: pd.DataFrame, today: date) -> pd.DataFrame:
    """Gastos efetivos (data da compra/parcela <= hoje), sem movimentações internas."""
    return df[(df["kind"] == "expense") & (df["local_date"] <= today)]


def by_category(df: pd.DataFrame, month: str, today: date) -> pd.DataFrame:
    exp = spent_until(df, today)
    cur = exp[exp["month"] == month].groupby("category_pt")["spend"].sum()
    prev = exp[exp["month"] == month_add(month, -1)].groupby("category_pt")["spend"].sum()
    out = pd.DataFrame({"atual": cur, "anterior": prev}).fillna(0)
    out["variacao"] = out["atual"] - out["anterior"]
    out = out[(out["atual"].abs() > 0.005) | (out["anterior"].abs() > 0.005)]
    return out.sort_values("atual", ascending=False).round(2).reset_index(names="categoria")


def top_counterparties(df: pd.DataFrame, month: str, today: date, n: int = 10) -> pd.DataFrame:
    exp = spent_until(df, today)
    exp = exp[(exp["month"] == month) & (exp["spend"] > 0)]
    g = exp.groupby("counterparty").agg(total=("spend", "sum"), vezes=("spend", "size"))
    return g.sort_values("total", ascending=False).head(n).round(2).reset_index()


def monthly_series(df: pd.DataFrame, today: date, months: int = 12) -> pd.DataFrame:
    exp = spent_until(df, today)
    cur = pd.Period(today, freq="M")
    keep = [str(cur - i) for i in range(months - 1, -1, -1)]
    s = exp[exp["month"].isin(keep)].groupby("month")["spend"].sum().reindex(keep, fill_value=0)
    inc = df[(df["kind"] == "income") & df["month"].isin(keep)].groupby("month")["amount"].sum()
    return pd.DataFrame({"mes": keep, "gastos": s.values.round(2),
                         "entradas": inc.reindex(keep, fill_value=0).values.round(2)})
