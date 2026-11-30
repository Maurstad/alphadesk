"""Provider adapter interfaces.

Analysis modules must never import a concrete provider. They receive
normalized models (see `app.models.market`) from services that use these
interfaces. Credentials are read from server-side settings only.
"""

from __future__ import annotations

from datetime import date
from enum import StrEnum
from typing import Protocol, runtime_checkable

from pydantic import BaseModel, ConfigDict

from app.models.market import DailyBar, DataSource, FundamentalFact, FxRate


class ProviderCapability(StrEnum):
    DAILY_PRICES = "daily_prices"
    FUNDAMENTALS = "fundamentals"
    FX_RATES = "fx_rates"
    CORPORATE_ACTIONS = "corporate_actions"


class ProviderStatus(BaseModel):
    """Public, non-secret description of a provider's state."""

    model_config = ConfigDict(frozen=True)

    source: DataSource
    display_name: str
    capabilities: list[ProviderCapability]
    configured: bool
    implemented: bool


@runtime_checkable
class DailyPriceProvider(Protocol):
    source: DataSource

    def fetch_daily_bars(self, symbol: str, start: date, end: date) -> list[DailyBar]: ...


@runtime_checkable
class FundamentalsProvider(Protocol):
    source: DataSource

    def fetch_fundamentals(self, symbol: str) -> list[FundamentalFact]: ...


@runtime_checkable
class FxRateProvider(Protocol):
    source: DataSource

    def fetch_fx_rates(self, base: str, quote: str, start: date, end: date) -> list[FxRate]: ...
