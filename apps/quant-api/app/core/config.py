"""Application configuration.

All configuration comes from environment variables (optionally a local `.env`
file that is never committed). Secrets are typed as ``SecretStr`` so they are
never printed in logs or reprs. Settings are validated once at startup.
"""

from __future__ import annotations

from functools import lru_cache
from pathlib import Path
from typing import Literal

from pydantic import Field, SecretStr, field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

Environment = Literal["development", "test", "production"]
LogLevel = Literal["DEBUG", "INFO", "WARNING", "ERROR", "CRITICAL"]


class Settings(BaseSettings):
    """Runtime settings for the quant API. Server-side only."""

    model_config = SettingsConfigDict(
        env_prefix="QUANT_API_",
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
        env_ignore_empty=True,
        frozen=True,
    )

    environment: Environment = "development"
    log_level: LogLevel = "INFO"
    log_json: bool = True
    cors_origins: list[str] = Field(default_factory=lambda: ["http://localhost:3000"])

    # Product constants that analysis code must read from configuration,
    # never hard-code. Values come from the product specification.
    base_currency: str = "NOK"
    min_market_cap_usd: float = Field(default=2_000_000_000, gt=0)
    min_avg_daily_value_usd: float = Field(default=2_000_000, gt=0)
    liquidity_lookback_days: int = Field(default=60, gt=0)

    # Supabase (server-side service access). Optional in Phase 1.
    supabase_url: str | None = None
    supabase_service_role_key: SecretStr | None = None

    # External data providers. None of these are required and no provider is assumed
    # to be available. Stage 1 sources (SEC EDGAR, Norges Bank) need no API key.
    fmp_api_key: SecretStr | None = None
    eodhd_api_key: SecretStr | None = None
    # SEC asks automated clients to identify themselves ("<name> <contact>"). No default:
    # the owner chooses the value and it lives only in the environment.
    sec_edgar_user_agent: str | None = Field(default=None, min_length=5, max_length=200)

    # Raw payload store: unchanged provider responses, kept outside the repository.
    # Unset = nothing may be stored (fail closed).
    raw_store_dir: Path | None = None

    # HTTP client limits per source. Requests per second are upper bounds; SEC's fair
    # access limit is 10/s, so the default stays below it.
    http_timeout_seconds: float = Field(default=30.0, gt=0, le=300, allow_inf_nan=False)
    http_max_attempts: int = Field(default=5, ge=1, le=10)
    sec_edgar_max_requests_per_second: float = Field(default=5.0, gt=0, le=10, allow_inf_nan=False)
    norges_bank_max_requests_per_second: float = Field(
        default=1.0, gt=0, le=10, allow_inf_nan=False
    )
    xbrl_filings_max_requests_per_second: float = Field(
        default=1.0, gt=0, le=10, allow_inf_nan=False
    )

    @field_validator("base_currency")
    @classmethod
    def _currency_code(cls, value: str) -> str:
        code = value.strip().upper()
        if len(code) != 3 or not code.isalpha():
            raise ValueError("base_currency must be an ISO 4217 three-letter code")
        return code

    @field_validator("sec_edgar_user_agent")
    @classmethod
    def _user_agent(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        if any(ch in cleaned for ch in "\r\n") or len(cleaned.split()) < 2:
            raise ValueError("sec_edgar_user_agent must be '<name> <contact>' on one line")
        return cleaned

    @field_validator("raw_store_dir")
    @classmethod
    def _absolute_store(cls, value: Path | None) -> Path | None:
        if value is not None and not value.is_absolute():
            raise ValueError("raw_store_dir must be an absolute path")
        return value

    @field_validator("cors_origins")
    @classmethod
    def _no_wildcard_origin(cls, value: list[str]) -> list[str]:
        if "*" in value:
            raise ValueError("wildcard CORS origin is not allowed")
        return value


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    """Return process-wide settings (cached)."""
    return Settings()
