from __future__ import annotations

import os
from dataclasses import dataclass
from pathlib import Path

from dotenv import load_dotenv

ROOT = Path(__file__).resolve().parent.parent


@dataclass(frozen=True)
class Settings:
    client_id: str
    client_secret: str
    item_ids: list[str]
    database_path: Path


def load_settings() -> Settings:
    load_dotenv(ROOT / ".env")
    missing = [k for k in ("PLUGGY_CLIENT_ID", "PLUGGY_SECRET", "PLUGGY_ITEM_IDS")
               if not os.getenv(k)]
    if missing:
        raise RuntimeError(f"Variáveis faltando no .env: {', '.join(missing)}")
    return Settings(
        client_id=os.environ["PLUGGY_CLIENT_ID"],
        client_secret=os.environ["PLUGGY_SECRET"],
        item_ids=[i.strip() for i in os.environ["PLUGGY_ITEM_IDS"].split(",") if i.strip()],
        database_path=Path(os.getenv("DATABASE_PATH", ROOT / "data" / "finance.db")),
    )
