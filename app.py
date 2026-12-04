"""Dashboard v1 — previsão de gastos do próximo mês + métricas.

Rodar: .venv/bin/streamlit run app.py
"""

from __future__ import annotations

import json
from datetime import date, datetime

import pandas as pd
import plotly.graph_objects as go
import streamlit as st

from finance import analytics as A
from finance.config import load_settings
from finance.db import connect, get_setting, set_setting
from finance.sync import sync_from_settings

# Paleta categórica de referência (skill dataviz), ordem fixa.
BLUE, ORANGE = "#257de0", "#f47230"
MESES = ["jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez"]

st.set_page_config(page_title="Controle Financeiro", page_icon="💸", layout="wide")


def brl(v: float) -> str:
    s = f"{abs(v):,.2f}".replace(",", "X").replace(".", ",").replace("X", ".")
    return f"-R$ {s}" if v < 0 else f"R$ {s}"


def mes_label(m: str) -> str:
    y, mm = m.split("-")
    return f"{MESES[int(mm) - 1]}/{y}"


@st.cache_resource
def get_conn():
    return connect(load_settings().database_path)


conn = get_conn()
today = date.today()

# ----------------------------------------------------------------- barra lateral
with st.sidebar:
    st.header("Configurações")
    salary = st.number_input("Salário líquido mensal (R$)", min_value=0.0, step=100.0,
                             value=float(get_setting(conn, "salary", 0.0)), format="%.2f")
    if salary != get_setting(conn, "salary", 0.0):
        set_setting(conn, "salary", salary)

    st.divider()
    if st.button("🔄 Sincronizar agora", width="stretch"):
        with st.spinner("Buscando dados na Pluggy…"):
            res = sync_from_settings()
        (st.success if res["status"] == "ok" else st.warning)(
            f"Sync {res['status']}: {res['transactions']} transações")
        for e in res["errors"]:
            st.caption(f"⚠️ {e}")
    last = conn.execute(
        "SELECT finished_at, status, stats_json FROM sync_runs WHERE finished_at IS NOT NULL "
        "ORDER BY id DESC LIMIT 1").fetchone()
    if last:
        when = datetime.fromisoformat(last["finished_at"]).astimezone().strftime("%d/%m %H:%M")
        items = json.loads(last["stats_json"] or "{}").get("items", {})
        upd = [v.get("lastUpdatedAt") for v in items.values() if v.get("lastUpdatedAt")]
        st.caption(f"Último sync: {when} ({last['status']})")
        if upd:
            src = pd.Timestamp(min(upd)).tz_convert(A.TZ).strftime("%d/%m %H:%M")
            st.caption(f"Dados atualizados pelo Meu Pluggy em {src}")
    else:
        st.info("Nenhum sync ainda. Clique em **Sincronizar agora**.")

df = A.load_transactions(conn)
bills = A.load_bills(conn)
if df.empty:
    st.title("💸 Controle Financeiro")
    st.info("Sem transações ainda: rode o sync pela barra lateral.")
    st.stop()

tab_prev, tab_gastos, tab_tx = st.tabs(["📅 Próximo mês", "📊 Onde gastei", "🧾 Transações"])

# ----------------------------------------------------------------- previsão
with tab_prev:
    next_months = [A.month_add(str(pd.Period(today, freq="M")), i) for i in range(1, 7)]
    c1, c2, c3 = st.columns([2, 1, 1])
    target = c1.selectbox("Mês", next_months, format_func=mes_label, index=0)
    inc_card = c2.toggle("Estimar compras futuras no cartão", value=True,
                         help="Média das compras à vista das últimas 3 faturas, proporcional "
                              "ao que ainda falta do ciclo da fatura.")
    inc_other = c3.toggle("Incluir outros gastos da conta", value=True,
                          help="Média dos Pix/débitos dos últimos 3 meses que não são recorrentes.")
    excluded = set(get_setting(conn, "excluded_recurring", []))
    fc = A.forecast_month(df, bills, target, today, salary, include_card_estimate=inc_card,
                          include_bank_other=inc_other, excluded_recurring=excluded)

    st.subheader(f"Previsão para {mes_label(target)}")
    m1, m2, m3 = st.columns(3)
    m1.metric("Sobra prevista", brl(fc.remaining) if salary else "—",
              help="Salário − gastos previstos")
    m2.metric("Gastos previstos", brl(fc.total))
    m3.metric("Salário informado", brl(salary) if salary else "—")
    if not salary:
        st.warning("Informe o salário na barra lateral para ver quanto sobra.")
    elif fc.remaining < 0:
        st.error(f"⚠️ A previsão passa do salário em {brl(-fc.remaining)}.")

    lines = pd.DataFrame([{"Item": l.label, "Valor": l.amount,
                           "Tipo": "estimativa" if l.estimate else "já lançado",
                           "Como foi calculado": l.detail} for l in fc.lines])
    st.dataframe(lines, hide_index=True, width="stretch",
                 column_config={"Valor": st.column_config.NumberColumn(format="R$ %.2f")})

    e1, e2 = st.columns(2)
    with e1.expander(f"Parcelas nesta fatura ({len(fc.installments)})"):
        st.dataframe(
            fc.installments.rename(columns={
                "local_date": "Data", "description": "Descrição", "spend": "Valor",
                "installment_number": "Parcela", "total_installments": "de",
                "category_pt": "Categoria"}),
            hide_index=True, width="stretch",
            column_config={"Valor": st.column_config.NumberColumn(format="R$ %.2f")})
    with e2.expander(f"Recorrentes da conta ({0 if fc.recurring is None else len(fc.recurring)})"):
        all_rec = A.detect_recurring(df, today)
        if all_rec.empty:
            st.caption("Nenhum débito recorrente detectado.")
        else:
            st.dataframe(
                fc.recurring.rename(columns={
                    "counterparty": "Favorecido", "months": "Meses", "expected": "Valor esperado",
                    "last_month": "Último", "category_pt": "Categoria",
                    "paid_this_month": "Pago este mês"}),
                hide_index=True, width="stretch",
                column_config={"Valor esperado": st.column_config.NumberColumn(format="R$ %.2f")})
            new_excl = st.multiselect(
                "Ignorar na previsão (não é recorrente de verdade)",
                sorted(set(all_rec["counterparty"]) | excluded), default=sorted(excluded))
            if set(new_excl) != excluded:
                set_setting(conn, "excluded_recurring", new_excl)
                st.rerun()

    with st.expander("Conferência: transações × total oficial das faturas"):
        st.caption("A diferença costuma vir de juros, encargos ou saldo anterior "
                   "que entram na fatura mas não como transação.")
        st.dataframe(A.bill_check(df, bills).rename(columns={
            "bill_month": "Fatura", "total_amount": "Total oficial",
            "transacoes": "Soma das transações", "diferenca": "Diferença"}),
            hide_index=True, width="stretch",
            column_config={c: st.column_config.NumberColumn(format="R$ %.2f")
                           for c in ("Total oficial", "Soma das transações", "Diferença")})

# ----------------------------------------------------------------- métricas
with tab_gastos:
    series = A.monthly_series(df, today)
    months = list(reversed(series["mes"].tolist()))
    month = st.selectbox("Mês", months, format_func=mes_label, key="metric_month")

    cats = A.by_category(df, month, today)
    total = cats["atual"].sum()
    prev_total = cats["anterior"].sum()
    k1, k2, k3 = st.columns(3)
    k1.metric(f"Gasto em {mes_label(month)}", brl(total),
              delta=brl(total - prev_total), delta_color="inverse",
              help="Cartão + conta, sem pagamento de fatura nem transferências entre contas suas. "
                   "Parcelas contam no mês de cada parcela.")
    row = series[series["mes"] == month].iloc[0]
    k2.metric("Entradas", brl(row["entradas"]))
    k3.metric("Mês anterior", brl(prev_total))

    left, right = st.columns([3, 2])
    with left:
        st.markdown("**Por categoria**")
        pos = cats[cats["atual"] > 0].sort_values("atual")
        fig = go.Figure(go.Bar(
            x=pos["atual"], y=pos["categoria"], orientation="h", marker_color=BLUE,
            customdata=pos[["anterior", "variacao"]],
            text=[brl(v) for v in pos["atual"]], textposition="outside", cliponaxis=False,
            hovertemplate="<b>%{y}</b><br>Este mês: R$ %{x:,.2f}"
                          "<br>Mês anterior: R$ %{customdata[0]:,.2f}"
                          "<br>Variação: R$ %{customdata[1]:,.2f}<extra></extra>"))
        fig.update_layout(height=max(260, 28 * len(pos) + 60), margin=dict(l=0, r=80, t=10, b=10),
                          xaxis=dict(showgrid=True, gridcolor="rgba(128,128,128,0.15)",
                                     tickprefix="R$ ", showticklabels=False),
                          yaxis=dict(title=None), bargap=0.35, showlegend=False)
        st.plotly_chart(fig, width="stretch")
    with right:
        st.markdown("**Maiores favorecidos**")
        st.dataframe(A.top_counterparties(df, month, today).rename(
            columns={"counterparty": "Onde", "total": "Total", "vezes": "Vezes"}),
            hide_index=True, width="stretch",
            column_config={"Total": st.column_config.NumberColumn(format="R$ %.2f")})
        with st.expander("Tabela por categoria"):
            st.dataframe(cats.rename(columns={"categoria": "Categoria", "atual": "Este mês",
                                              "anterior": "Mês anterior",
                                              "variacao": "Variação"}),
                         hide_index=True, width="stretch",
                         column_config={c: st.column_config.NumberColumn(format="R$ %.2f")
                                        for c in ("Este mês", "Mês anterior", "Variação")})

    st.markdown("**Gastos × entradas — últimos 12 meses**")
    x = [mes_label(m) for m in series["mes"]]
    fig2 = go.Figure()
    for col, name, color in (("gastos", "Gastos", BLUE), ("entradas", "Entradas", ORANGE)):
        fig2.add_trace(go.Scatter(
            x=x, y=series[col], name=name, mode="lines+markers",
            line=dict(color=color, width=2), marker=dict(size=8),
            hovertemplate=f"{name}: R$ %{{y:,.2f}}<extra></extra>"))
    fig2.update_layout(height=320, hovermode="x unified", margin=dict(l=0, r=0, t=10, b=10),
                       legend=dict(orientation="h", y=1.1, x=0),
                       yaxis=dict(tickprefix="R$ ", gridcolor="rgba(128,128,128,0.15)"))
    st.plotly_chart(fig2, width="stretch")

# ----------------------------------------------------------------- transações
with tab_tx:
    f1, f2, f3, f4 = st.columns([1, 1, 1, 2])
    tx_month = f1.selectbox("Mês", ["Todos"] + months, format_func=lambda m: m if m == "Todos"
                            else mes_label(m), key="tx_month")
    acc = f2.selectbox("Conta", ["Todas", "Cartão", "Conta corrente"])
    cat = f3.selectbox("Categoria", ["Todas"] + sorted(df["category_pt"].unique()))
    q = f4.text_input("Buscar descrição")
    view = df[df["local_date"] <= today]
    if tx_month != "Todos":
        view = view[view["month"] == tx_month]
    if acc != "Todas":
        view = view[(view["account_type"] == "CREDIT") == (acc == "Cartão")]
    if cat != "Todas":
        view = view[view["category_pt"] == cat]
    if q:
        view = view[view["description"].str.contains(q, case=False, na=False)]
    view = view.sort_values("date", ascending=False)
    st.caption(f"{len(view)} transações · gasto líquido {brl(view['spend'].sum())}")
    st.dataframe(
        view.assign(conta=view["account_type"].map({"CREDIT": "Cartão"}).fillna("Conta"),
                    tipo=view["kind"].map({"expense": "gasto", "income": "entrada",
                                           "internal": "interna"}))
        [["local_date", "description", "amount", "category_pt", "conta", "tipo", "status"]]
        .rename(columns={"local_date": "Data", "description": "Descrição", "amount": "Valor",
                         "category_pt": "Categoria", "conta": "Conta", "tipo": "Tipo",
                         "status": "Status"}),
        hide_index=True, width="stretch", height=560,
        column_config={"Valor": st.column_config.NumberColumn(format="R$ %.2f")})
