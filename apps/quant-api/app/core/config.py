"""Application configuration.

All configuration comes from environment variables (optionally a local `.env`
file that is never committed). Secrets are typed as ``SecretStr`` so they are
never printed in logs or reprs. Settings are validated once at startup.
"""

from __future__ import annotations

from functools import lru_cache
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

    # External data providers. None of these are required in Phase 1 and no
    # provider is assumed to be available.
    fmp_api_key: SecretStr | None = None
    eodhd_api_key: SecretStr | None = None
    sec_edgar_user_agent: str | None = None
    fx_provider_api_key: SecretStr | None = None

    @field_validator("base_currency")
    @classmethod
    def _currency_code(cls, value: str) -> str:
        code = value.strip().upper()
        if len(code) != 3 or not code.isalpha():
            raise ValueError("base_currency must be an ISO 4217 three-letter code")
        return code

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
