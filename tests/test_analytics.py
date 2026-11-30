"""Testes da previsão e das métricas com dados sintéticos (nunca dados reais)."""

from datetime import date

import pandas as pd
import pytest

from finance import analytics as A

TODAY = date(2026, 11, 20)


def tx(id, account_type, dt, amount, desc="Compra", category="Groceries", payment_type=None,
       bill_month=None, counterparty=None, inst=None, total=None, status="POSTED"):
    return {"id": id, "account_id": "card" if account_type == "CREDIT" else "bank",
            "account_type": account_type, "account_name": "x", "date": dt,
            "description": desc, "amount": amount, "status": status, "category": category,
            "payment_type": payment_type, "installment_number": inst,
            "total_installments": total, "bill_month": bill_month,
            "counterparty": counterparty or desc}


@pytest.fixture
def bills():
    # cartão fecha dia 1 e vence dia 8 do mesmo mês
    return pd.DataFrame([
        {"id": f"b{m}", "account_id": "card", "due_date": f"2026-{m:02d}-08",
         "closing_date": f"2026-{m:02d}-01", "total_amount": 1000.0, "minimum_payment": 0}
        for m in range(8, 12)])


@pytest.fixture
def df():
    rows = []
    # compras à vista de R$ 900 em cada uma das faturas 2026-09..2026-11
    for i, m in enumerate(["09", "10", "11"]):
        rows.append(tx(f"s{i}", "CREDIT", f"2026-{int(m)-1:02d}-15T12:00:00Z", 900.0,
                       payment_type="SINGLE", bill_month=f"2026-{m}"))
    # fatura de dezembro: uma compra à vista já feita + uma parcela + um estorno
    rows += [
        tx("d1", "CREDIT", "2026-11-10T12:00:00Z", 300.0, payment_type="SINGLE", bill_month="2026-12"),
        tx("d2", "CREDIT", "2026-12-13T03:00:00Z", 100.0, desc="TV 2/10", category="Electronics",
           payment_type="INSTALLMENT", bill_month="2026-12", inst=2, total=10, status="PENDING"),
        tx("d3", "CREDIT", "2026-11-12T12:00:00Z", -50.0, desc="Estorno de compra",
           category="Shopping", payment_type="SINGLE", bill_month="2026-12"),
        # pagamento da fatura no cartão: interno, não conta
        tx("d4", "CREDIT", "2026-11-08T12:00:00Z", -1000.0, desc="Pagamento recebido",
           category="Credit card payment", payment_type="SINGLE", bill_month="2026-12"),
        tx("j1", "CREDIT", "2027-01-13T03:00:00Z", 100.0, desc="TV 3/10", category="Electronics",
           payment_type="INSTALLMENT", bill_month="2027-01", inst=3, total=10, status="PENDING"),
    ]
    # conta corrente: aluguel recorrente (4 meses), pagamento de fatura (interno),
    # pix para si mesmo (interno), um gasto avulso e o salário
    for i, m in enumerate(["08", "09", "10", "11"]):
        rows.append(tx(f"r{i}", "BANK", f"2026-{m}-05T12:00:00Z", -1500.0,
                       desc="Transferência enviada pelo Pix|Imobiliaria", category="Transfers",
                       counterparty="Imobiliaria"))
        rows.append(tx(f"f{i}", "BANK", f"2026-{m}-08T12:00:00Z", -1000.0,
                       desc="Pagamento de fatura", category="Transfers"))
        rows.append(tx(f"i{i}", "BANK", f"2026-{m}-02T12:00:00Z", 5000.0,
                       desc="Transferência Recebida|Empresa", category="Salary"))
    rows.append(tx("p1", "BANK", "2026-10-20T12:00:00Z", -200.0,
                   desc="Transferência enviada pelo Pix|Eu Mesmo", category="Same person transfer"))
    rows.append(tx("o1", "BANK", "2026-10-21T12:00:00Z", -90.0,
                   desc="Compra no débito|Padaria", category="Eating out", counterparty="Padaria"))
    return A.classify(pd.DataFrame(rows))


def test_classify_signs_and_internal(df):
    by_id = df.set_index("id")
    assert by_id.loc["d1", "spend"] == 300 and by_id.loc["d1", "kind"] == "expense"
    assert by_id.loc["d3", "spend"] == -50  # estorno reduz o gasto
    assert by_id.loc["d4", "kind"] == "internal" and by_id.loc["d4", "spend"] == 0
    assert by_id.loc["f0", "kind"] == "internal"  # pagamento de fatura na conta
    assert by_id.loc["p1", "kind"] == "internal"  # pix para si mesmo
    assert by_id.loc["r0", "spend"] == 1500 and by_id.loc["r0", "kind"] == "expense"
    assert by_id.loc["i0", "kind"] == "income"
    assert by_id.loc["d1", "category_pt"] == "Supermercado"


def test_local_month_uses_brazil_timezone():
    d = A.classify(pd.DataFrame([tx("x", "BANK", "2026-12-01T02:00:00Z", -10.0)]))
    assert d.loc[0, "month"] == "2026-11"  # 23h do dia 30/11 em Brasília


def test_card_cycle(bills):
    cy = A.card_cycle_from_bills(bills)
    assert (cy.closing_day, cy.closing_offset) == (1, 0)
    assert cy.open_bill_month(TODAY) == "2026-12"
    assert cy.open_bill_month(date(2026, 12, 1)) == "2027-01"  # fecha no próprio dia 1
    assert cy.remaining_fraction("2026-12", TODAY) == pytest.approx(11 / 30)
    assert cy.remaining_fraction("2027-01", TODAY) == 1.0
    assert cy.remaining_fraction("2026-11", TODAY) == 0.0


def test_forecast_next_month(df, bills):
    fc = A.forecast_month(df, bills, "2026-12", TODAY, salary=5000)
    lines = {l.label: l.amount for l in fc.lines}
    assert lines["Fatura do cartão — já lançado"] == 350.0  # 300 + 100 − 50
    assert lines["Fatura do cartão — compras que ainda vão entrar"] == pytest.approx(900 * 11 / 30, abs=0.01)
    assert lines["Débitos recorrentes na conta"] == 1500.0
    assert lines["Outros gastos na conta (Pix, débito)"] == pytest.approx(30.0)  # 90 / 3 meses
    assert fc.total == pytest.approx(350 + 330 + 1500 + 30)
    assert fc.remaining == pytest.approx(5000 - fc.total)
    assert len(fc.installments) == 1


def test_forecast_toggles_and_exclusions(df, bills):
    fc = A.forecast_month(df, bills, "2027-01", TODAY, salary=5000, include_card_estimate=False,
                          include_bank_other=False, excluded_recurring={"imobiliaria"})
    assert [l.label for l in fc.lines] == ["Fatura do cartão — já lançado"]
    assert fc.total == 100.0


def test_closed_bill_has_no_estimate(df, bills):
    fc = A.forecast_month(df, bills, "2026-12", date(2026, 12, 3), salary=0)
    assert not any("ainda vão entrar" in l.label for l in fc.lines)


def test_recurring_requires_recent_activity(df):
    rec = A.detect_recurring(df, TODAY)
    assert rec["counterparty"].tolist() == ["Imobiliaria"]
    assert rec.loc[0, "paid_this_month"]
    # se parou há mais de 2 meses, deixa de ser recorrente
    assert A.detect_recurring(df, date(2027, 2, 10)).empty


def test_metrics(df):
    cats = A.by_category(df, "2026-11", TODAY).set_index("categoria")
    assert cats.loc["Transferências", "atual"] == 1500
    assert "Eletrônicos" not in cats.index  # parcela futura não conta como gasto ainda
    series = A.monthly_series(df, TODAY, months=4).set_index("mes")
    assert series.loc["2026-10", "gastos"] == 900 + 1500 + 90
    assert series.loc["2026-10", "entradas"] == 5000
    top = A.top_counterparties(df, "2026-10", TODAY)
    assert top.iloc[0]["counterparty"] == "Imobiliaria"


def test_bill_check(df, bills):
    chk = A.bill_check(df, bills).set_index("bill_month")
    assert chk.loc["2026-09", "transacoes"] == 900
    assert chk.loc["2026-09", "diferenca"] == 100
