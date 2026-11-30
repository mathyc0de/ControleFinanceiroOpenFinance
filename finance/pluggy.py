"""Cliente mínimo da API da Pluggy (somente leitura).

Notas sobre o comportamento real da API (verificado em 2026-11-30):
- `GET /items` não existe (405): os itemId precisam vir da configuração.
- `GET /transactions` foi descontinuado (410); usamos `GET /v2/transactions`,
  que pagina por cursor (`next` é uma query string pronta) e não aceita
  `from`/`pageSize`: devolve todo o histórico disponível, incluindo parcelas
  futuras do cartão (status PENDING, com `creditCardMetadata.billForecastDate`).
"""

from __future__ import annotations

import time

import httpx

BASE_URL = "https://api.pluggy.ai"


class PluggyError(RuntimeError):
    pass


class PluggyClient:
    def __init__(self, client_id: str, client_secret: str, *, base_url: str = BASE_URL,
                 transport: httpx.BaseTransport | None = None):
        self._client_id = client_id
        self._client_secret = client_secret
        self._http = httpx.Client(base_url=base_url, timeout=60, transport=transport)
        self._api_key: str | None = None
        self._api_key_at = 0.0

    # A apiKey vale 2h; renovamos com folga.
    def _key(self) -> str:
        if not self._api_key or time.time() - self._api_key_at > 90 * 60:
            r = self._http.post("/auth", json={"clientId": self._client_id,
                                               "clientSecret": self._client_secret})
            if r.status_code != 200:
                raise PluggyError(f"Falha na autenticação da Pluggy (HTTP {r.status_code})")
            self._api_key = r.json()["apiKey"]
            self._api_key_at = time.time()
        return self._api_key

    def _get(self, path: str, params: dict | None = None) -> dict:
        for attempt in range(4):
            r = self._http.get(path, params=params, headers={"X-API-KEY": self._key()})
            if r.status_code == 429 or r.status_code >= 500:
                time.sleep(2 ** attempt)
                continue
            if r.status_code != 200:
                msg = r.json().get("message", r.text[:200]) if r.headers.get(
                    "content-type", "").startswith("application/json") else r.text[:200]
                raise PluggyError(f"GET {path} -> HTTP {r.status_code}: {msg}")
            return r.json()
        raise PluggyError(f"GET {path} falhou após várias tentativas")

    def item(self, item_id: str) -> dict:
        return self._get(f"/items/{item_id}")

    def accounts(self, item_id: str) -> list[dict]:
        return self._get("/accounts", {"itemId": item_id})["results"]

    def transactions(self, account_id: str) -> list[dict]:
        out: list[dict] = []
        path, params = "/v2/transactions", {"accountId": account_id}
        while True:
            data = self._get(path, params)
            out.extend(data["results"])
            nxt = data.get("next")
            if not nxt:
                return out
            # `next` vem como "?accountId=...&after=..." (já codificado).
            path, params = "/v2/transactions" + nxt, None

    def bills(self, account_id: str) -> list[dict]:
        return self._get("/bills", {"accountId": account_id})["results"]
