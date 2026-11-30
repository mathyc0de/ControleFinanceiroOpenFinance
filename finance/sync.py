"""Sincronização Pluggy -> SQLite. Idempotente: upsert pelo id da Pluggy.

Uso: python -m finance.sync
"""

from __future__ import annotations

import json
import logging
import sqlite3
from datetime import datetime, timezone

from .config import Settings, load_settings
from .db import connect
from .pluggy import PluggyClient

log = logging.getLogger(__name__)


def _now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def _counterparty(t: dict) -> str:
    merchant = (t.get("merchant") or {})
    if merchant.get("businessName") or merchant.get("name"):
        return merchant.get("businessName") or merchant["name"]
    desc = t.get("description") or ""
    # Nubank: "Transferência enviada pelo Pix|FULANO DE TAL"
    if "|" in desc:
        return desc.split("|", 1)[1].strip()
    return desc.strip()


def _upsert_account(conn: sqlite3.Connection, item_id: str, a: dict) -> None:
    cd = a.get("creditData") or {}
    conn.execute(
        """INSERT INTO accounts(id, item_id, name, type, subtype, balance, currency,
               credit_limit, available_credit, balance_due_date, updated_at)
           VALUES (?,?,?,?,?,?,?,?,?,?,?)
           ON CONFLICT(id) DO UPDATE SET name=excluded.name, type=excluded.type,
               subtype=excluded.subtype, balance=excluded.balance,
               currency=excluded.currency, credit_limit=excluded.credit_limit,
               available_credit=excluded.available_credit,
               balance_due_date=excluded.balance_due_date, updated_at=excluded.updated_at""",
        (a["id"], item_id, a.get("name"), a.get("type"), a.get("subtype"), a.get("balance"),
         a.get("currencyCode"), cd.get("creditLimit"), cd.get("availableCreditLimit"),
         cd.get("balanceDueDate"), _now()))


def _upsert_transactions(conn: sqlite3.Connection, account_id: str, txs: list[dict]) -> int:
    for t in txs:
        cc = t.get("creditCardMetadata") or {}
        conn.execute(
            """INSERT INTO transactions(id, account_id, date, description, amount, type, status,
                   pluggy_category, operation_type, payment_type, installment_number,
                   total_installments, bill_month, counterparty, raw_json)
               VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)
               ON CONFLICT(id) DO UPDATE SET date=excluded.date,
                   description=excluded.description, amount=excluded.amount,
                   type=excluded.type, status=excluded.status,
                   pluggy_category=excluded.pluggy_category,
                   operation_type=excluded.operation_type,
                   payment_type=excluded.payment_type,
                   installment_number=excluded.installment_number,
                   total_installments=excluded.total_installments,
                   bill_month=excluded.bill_month, counterparty=excluded.counterparty,
                   raw_json=excluded.raw_json""",  # user_category é preservada
            (t["id"], account_id, t["date"], t.get("description"), t["amount"], t.get("type"),
             t.get("status"), t.get("category"), t.get("operationType"), cc.get("paymentType"),
             cc.get("installmentNumber"), cc.get("totalInstallments"),
             cc.get("billForecastDate"), _counterparty(t), json.dumps(t, ensure_ascii=False)))
    # A API devolve o histórico completo: transações pendentes que sumiram
    # (canceladas/substituídas) são removidas para não inflar a previsão.
    ids = [t["id"] for t in txs]
    if ids:
        placeholders = ",".join("?" * len(ids))
        cur = conn.execute(
            f"DELETE FROM transactions WHERE account_id=? AND status='PENDING' "
            f"AND id NOT IN ({placeholders})", (account_id, *ids))
        if cur.rowcount:
            log.info("Removidas %d transações pendentes que sumiram da origem", cur.rowcount)
    return len(txs)


def _upsert_bills(conn: sqlite3.Connection, account_id: str, bills: list[dict]) -> None:
    for b in bills:
        conn.execute(
            """INSERT INTO bills(id, account_id, due_date, closing_date, total_amount, minimum_payment)
               VALUES (?,?,?,?,?,?)
               ON CONFLICT(id) DO UPDATE SET due_date=excluded.due_date,
                   closing_date=excluded.closing_date, total_amount=excluded.total_amount,
                   minimum_payment=excluded.minimum_payment""",
            (b["id"], account_id, (b.get("dueDate") or "")[:10],
             (b.get("billClosingDate") or "")[:10], b.get("totalAmount"),
             b.get("minimumPaymentAmount")))


def run_sync(conn: sqlite3.Connection, client: PluggyClient, item_ids: list[str]) -> dict:
    started = _now()
    run_id = conn.execute("INSERT INTO sync_runs(started_at, status) VALUES (?, 'running')",
                          (started,)).lastrowid
    conn.commit()
    stats: dict = {"items": {}, "transactions": 0}
    errors: list[str] = []
    for item_id in item_ids:
        try:
            item = client.item(item_id)
            stats["items"][item_id] = {"status": item.get("status"),
                                       "lastUpdatedAt": item.get("lastUpdatedAt")}
            if item.get("status") not in ("UPDATED", "UPDATING", "OUTDATED"):
                errors.append(f"item {item_id[:8]}… com status {item.get('status')}")
            for a in client.accounts(item_id):
                _upsert_account(conn, item_id, a)
                stats["transactions"] += _upsert_transactions(
                    conn, a["id"], client.transactions(a["id"]))
                if a.get("type") == "CREDIT":
                    _upsert_bills(conn, a["id"], client.bills(a["id"]))
            conn.commit()
        except Exception as e:  # um item com problema não derruba os outros
            conn.rollback()
            errors.append(f"item {item_id[:8]}…: {e}")
            log.exception("Falha ao sincronizar item %s", item_id[:8])
    status = "ok" if not errors else ("partial" if stats["transactions"] else "error")
    conn.execute("UPDATE sync_runs SET finished_at=?, status=?, stats_json=?, error=? WHERE id=?",
                 (_now(), status, json.dumps(stats), "\n".join(errors) or None, run_id))
    conn.commit()
    return {"status": status, "errors": errors, **stats}


def sync_from_settings(settings: Settings | None = None) -> dict:
    s = settings or load_settings()
    conn = connect(s.database_path)
    try:
        return run_sync(conn, PluggyClient(s.client_id, s.client_secret), s.item_ids)
    finally:
        conn.close()


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO, format="%(levelname)s %(message)s")
    logging.getLogger("httpx").setLevel(logging.WARNING)
    result = sync_from_settings()
    print(f"Sync {result['status']}: {result['transactions']} transações")
    for e in result["errors"]:
        print("  erro:", e)
