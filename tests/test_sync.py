"""Sync contra uma Pluggy falsa (httpx.MockTransport): paginação, idempotência e
preservação da categoria manual."""

import json

import httpx

from finance.db import connect
from finance.pluggy import PluggyClient
from finance.sync import run_sync

ITEM = "11111111-1111-1111-1111-111111111111"


def make_tx(id, amount, desc="Compra", status="POSTED"):
    return {"id": id, "date": "2026-11-10T12:00:00.000Z", "description": desc, "amount": amount,
            "type": "DEBIT", "status": status, "category": "Groceries", "merchant": None,
            "operationType": None,
            "creditCardMetadata": {"paymentType": "SINGLE", "billForecastDate": "2026-12"}}


class FakePluggy:
    def __init__(self):
        self.card_txs = [make_tx("t1", 10.0), make_tx("t2", 20.0),
                         make_tx("t3", 30.0, status="PENDING")]
        self.auth_calls = 0

    def handler(self, request: httpx.Request) -> httpx.Response:
        p = request.url.path
        if p == "/auth":
            self.auth_calls += 1
            return httpx.Response(200, json={"apiKey": "k"})
        assert request.headers["X-API-KEY"] == "k"
        if p == f"/items/{ITEM}":
            return httpx.Response(200, json={"id": ITEM, "status": "UPDATED",
                                             "lastUpdatedAt": "2026-11-30T10:00:00Z"})
        if p == "/accounts":
            return httpx.Response(200, json={"results": [
                {"id": "card", "type": "CREDIT", "subtype": "CREDIT_CARD", "name": "Cartão",
                 "balance": 60, "currencyCode": "BRL", "creditData": {"creditLimit": 1000}}]})
        if p == "/v2/transactions":
            # duas páginas: a primeira com 2 itens e cursor
            if "after" in request.url.params:
                return httpx.Response(200, json={"results": self.card_txs[2:], "next": None})
            return httpx.Response(200, json={"results": self.card_txs[:2],
                                             "next": "?accountId=card&after=abc%3D%3D"})
        if p == "/bills":
            return httpx.Response(200, json={"results": [
                {"id": "b1", "dueDate": "2026-11-08T00:00:00Z",
                 "billClosingDate": "2026-11-01T00:00:00Z", "totalAmount": 60}]})
        return httpx.Response(404, json={"message": "not found"})


def setup():
    fake = FakePluggy()
    client = PluggyClient("id", "secret", transport=httpx.MockTransport(fake.handler))
    return fake, client, connect(":memory:")


def test_sync_paginates_and_is_idempotent():
    fake, client, conn = setup()
    r1 = run_sync(conn, client, [ITEM])
    r2 = run_sync(conn, client, [ITEM])
    assert r1["status"] == r2["status"] == "ok"
    assert r1["transactions"] == 3
    assert conn.execute("SELECT COUNT(*) FROM transactions").fetchone()[0] == 3
    assert conn.execute("SELECT COUNT(*) FROM bills").fetchone()[0] == 1
    assert fake.auth_calls == 1  # apiKey reaproveitada
    runs = conn.execute("SELECT status, stats_json FROM sync_runs").fetchall()
    assert len(runs) == 2 and json.loads(runs[0]["stats_json"])["transactions"] == 3


def test_sync_preserves_manual_category_and_updates_values():
    fake, client, conn = setup()
    run_sync(conn, client, [ITEM])
    conn.execute("UPDATE transactions SET user_category='Lazer' WHERE id='t1'")
    fake.card_txs[0]["amount"] = 15.0
    run_sync(conn, client, [ITEM])
    row = conn.execute("SELECT amount, user_category FROM transactions WHERE id='t1'").fetchone()
    assert (row["amount"], row["user_category"]) == (15.0, "Lazer")


def test_sync_removes_vanished_pending():
    fake, client, conn = setup()
    run_sync(conn, client, [ITEM])
    fake.card_txs = fake.card_txs[:2]  # a pendente t3 sumiu da origem
    run_sync(conn, client, [ITEM])
    ids = {r[0] for r in conn.execute("SELECT id FROM transactions")}
    assert ids == {"t1", "t2"}


def test_sync_reports_item_errors_without_crashing():
    fake, client, conn = setup()
    res = run_sync(conn, client, ["22222222-2222-2222-2222-222222222222"])
    assert res["status"] == "error" and res["errors"]
