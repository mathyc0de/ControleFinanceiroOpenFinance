"""Banco local (SQLite). Fonte da verdade do app; a Pluggy é só a origem dos dados.

Todas as tabelas já têm `user_id` (default 1) para facilitar o multiusuário da v2.
"""

from __future__ import annotations

import json
import sqlite3
from pathlib import Path

SCHEMA = """
CREATE TABLE IF NOT EXISTS accounts (
    id TEXT PRIMARY KEY,               -- id da Pluggy
    user_id INTEGER NOT NULL DEFAULT 1,
    item_id TEXT NOT NULL,
    name TEXT, type TEXT, subtype TEXT,
    balance REAL, currency TEXT,
    credit_limit REAL, available_credit REAL, balance_due_date TEXT,
    updated_at TEXT
);
CREATE TABLE IF NOT EXISTS transactions (
    id TEXT PRIMARY KEY,               -- id da Pluggy
    user_id INTEGER NOT NULL DEFAULT 1,
    account_id TEXT NOT NULL REFERENCES accounts(id),
    date TEXT NOT NULL,                -- ISO, UTC
    description TEXT,
    amount REAL NOT NULL,              -- sinal original da Pluggy
    type TEXT, status TEXT,
    pluggy_category TEXT,
    user_category TEXT,                -- v2: correção manual, nunca sobrescrita pelo sync
    operation_type TEXT,
    payment_type TEXT,                 -- SINGLE / INSTALLMENT (cartão)
    installment_number INTEGER, total_installments INTEGER,
    bill_month TEXT,                   -- YYYY-MM da fatura (cartão)
    counterparty TEXT,
    raw_json TEXT
);
CREATE INDEX IF NOT EXISTS ix_tx_account_date ON transactions(account_id, date);
CREATE TABLE IF NOT EXISTS bills (
    id TEXT PRIMARY KEY,
    user_id INTEGER NOT NULL DEFAULT 1,
    account_id TEXT NOT NULL,
    due_date TEXT, closing_date TEXT,
    total_amount REAL, minimum_payment REAL
);
CREATE TABLE IF NOT EXISTS settings (
    user_id INTEGER NOT NULL DEFAULT 1,
    key TEXT NOT NULL,
    value TEXT,
    PRIMARY KEY (user_id, key)
);
CREATE TABLE IF NOT EXISTS sync_runs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id INTEGER NOT NULL DEFAULT 1,
    started_at TEXT, finished_at TEXT,
    status TEXT, stats_json TEXT, error TEXT
);
"""


def connect(path: str | Path) -> sqlite3.Connection:
    if str(path) != ":memory:":
        Path(path).parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(str(path), check_same_thread=False)
    conn.row_factory = sqlite3.Row
    conn.executescript(SCHEMA)
    return conn


def get_setting(conn: sqlite3.Connection, key: str, default=None, user_id: int = 1):
    row = conn.execute("SELECT value FROM settings WHERE user_id=? AND key=?",
                       (user_id, key)).fetchone()
    return json.loads(row["value"]) if row else default


def set_setting(conn: sqlite3.Connection, key: str, value, user_id: int = 1) -> None:
    conn.execute(
        "INSERT INTO settings(user_id, key, value) VALUES (?,?,?) "
        "ON CONFLICT(user_id, key) DO UPDATE SET value=excluded.value",
        (user_id, key, json.dumps(value)))
    conn.commit()
