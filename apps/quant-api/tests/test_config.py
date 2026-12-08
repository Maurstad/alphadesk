from __future__ import annotations

import pytest
from pydantic import ValidationError

from app.core.config import Settings


def test_defaults_match_product_spec() -> None:
    s = Settings(_env_file=None)  # type: ignore[call-arg]
    assert s.base_currency == "NOK"
    assert s.min_market_cap_usd == 2_000_000_000
    assert s.min_avg_daily_value_usd == 2_000_000
    assert s.liquidity_lookback_days == 60
    assert s.fmp_api_key is None


def test_reads_environment(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("QUANT_API_ENVIRONMENT", "production")
    monkeypatch.setenv("QUANT_API_EODHD_API_KEY", "xyz")
    s = Settings(_env_file=None)  # type: ignore[call-arg]
    assert s.environment == "production"
    assert s.eodhd_api_key is not None
    assert "xyz" not in repr(s)


def test_rejects_invalid_currency() -> None:
    with pytest.raises(ValidationError):
        Settings(_env_file=None, base_currency="kroner")  # type: ignore[call-arg]


def test_rejects_wildcard_cors() -> None:
    with pytest.raises(ValidationError):
        Settings(_env_file=None, cors_origins=["*"])  # type: ignore[call-arg]


def test_rejects_invalid_environment() -> None:
    with pytest.raises(ValidationError):
        Settings(_env_file=None, environment="staging")  # type: ignore[call-arg]


def test_empty_values_are_unset(monkeypatch: pytest.MonkeyPatch) -> None:
    # `.env.example` leaves keys empty; empty must mean "not configured", not an empty secret.
    monkeypatch.setenv("QUANT_API_FMP_API_KEY", "")
    monkeypatch.setenv("QUANT_API_SUPABASE_SERVICE_ROLE_KEY", "")
    s = Settings(_env_file=None)  # type: ignore[call-arg]
    assert s.fmp_api_key is None
    assert s.supabase_service_role_key is None


def test_env_example_parses() -> None:
    from pathlib import Path

    example = Path(__file__).resolve().parents[3] / ".env.example"
    s = Settings(_env_file=example)  # type: ignore[call-arg]
    assert s.environment == "development"
    assert s.fmp_api_key is None
    assert s.base_currency == "NOK"


def test_stage1_settings_fail_closed_by_default() -> None:
    s = Settings(_env_file=None)  # type: ignore[call-arg]
    assert s.raw_store_dir is None
    assert s.sec_edgar_user_agent is None
    assert s.sec_edgar_max_requests_per_second <= 10


def test_sec_user_agent_must_name_a_client_and_contact() -> None:
    ok = Settings(_env_file=None, sec_edgar_user_agent=" AlphaDesk test@example.invalid ")  # type: ignore[call-arg]
    assert ok.sec_edgar_user_agent == "AlphaDesk test@example.invalid"
    for bad in ("AlphaDesk", "AlphaDesk\ntest@example.invalid"):
        with pytest.raises(ValidationError):
            Settings(_env_file=None, sec_edgar_user_agent=bad)  # type: ignore[call-arg]


def test_sec_rate_limit_cannot_exceed_fair_access_limit() -> None:
    with pytest.raises(ValidationError):
        Settings(_env_file=None, sec_edgar_max_requests_per_second=11)  # type: ignore[call-arg]


def test_raw_store_dir_must_be_absolute() -> None:
    with pytest.raises(ValidationError):
        Settings(_env_file=None, raw_store_dir="relative/raw")  # type: ignore[call-arg]
