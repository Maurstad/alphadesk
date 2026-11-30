"""The committed OpenAPI schema (source of the TS contracts) must match the live API."""

from __future__ import annotations

import json
from pathlib import Path

from app.core.config import Settings
from app.main import create_app

CONTRACT = Path(__file__).resolve().parents[3] / "packages" / "contracts" / "openapi.json"


def test_openapi_contract_is_up_to_date() -> None:
    app = create_app(Settings(_env_file=None, environment="test", log_json=False))  # type: ignore[call-arg]
    committed = json.loads(CONTRACT.read_text(encoding="utf-8"))
    assert committed == app.openapi(), "Run `pnpm contracts:generate` and commit the result"
