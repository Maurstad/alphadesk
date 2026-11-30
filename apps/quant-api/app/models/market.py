"""Normalized internal market-data formats.

Every provider adapter must convert its raw payload into these models. Analysis
code depends only on these types, never on a provider's format.
"""

from __future__ import annotations

from datetime import UTC, date, datetime
from decimal import Decimal
from enum import StrEnum

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator


class DataSource(StrEnum):
    """Identifies where a record came from. `DEMO_FIXTURE` is never production data."""

    FMP = "fmp"
    EODHD = "eodhd"
    SEC_EDGAR = "sec_edgar"
    FX_PROVIDER = "fx_provider"
    MANUAL = "manual"
    DEMO_FIXTURE = "demo_fixture"


class Provenance(BaseModel):
    """Where and when a record was obtained. Required on all external data."""

    model_config = ConfigDict(frozen=True)

    source: DataSource
    fetched_at: datetime
    source_reference: str | None = Field(default=None, max_length=500)

    @field_validator("fetched_at")
    @classmethod
    def _tz_aware(cls, value: datetime) -> datetime:
        if value.tzinfo is None:
            raise ValueError("fetched_at must be timezone-aware")
        return value.astimezone(UTC)


def _currency(value: str) -> str:
    code = value.strip().upper()
    if len(code) != 3 or not code.isalpha():
        raise ValueError("currency must be an ISO 4217 three-letter code")
    return code


class DailyBar(BaseModel):
    """One end-of-day bar in the instrument's trading currency.

    Raw (unadjusted) prices are stored as delivered. Adjusted close is kept
    separately so adjustments can be audited against corporate actions.
    """

    model_config = ConfigDict(frozen=True)

    symbol: str = Field(min_length=1, max_length=32)
    trade_date: date
    open: Decimal = Field(gt=0)
    high: Decimal = Field(gt=0)
    low: Decimal = Field(gt=0)
    close: Decimal = Field(gt=0)
    adjusted_close: Decimal | None = Field(default=None, gt=0)
    volume: int = Field(ge=0)
    currency: str
    provenance: Provenance

    _check_currency = field_validator("currency")(_currency)

    @model_validator(mode="after")
    def _ohlc_consistent(self) -> DailyBar:
        if self.high < self.low:
            raise ValueError("high must be >= low")
        if not (self.low <= self.open <= self.high and self.low <= self.close <= self.high):
            raise ValueError("open and close must lie within [low, high]")
        return self


class FxRate(BaseModel):
    """Exchange rate: 1 unit of `base` = `rate` units of `quote` on `rate_date`."""

    model_config = ConfigDict(frozen=True)

    base: str
    quote: str
    rate_date: date
    rate: Decimal = Field(gt=0)
    provenance: Provenance

    _check_base = field_validator("base")(_currency)
    _check_quote = field_validator("quote")(_currency)

    @model_validator(mode="after")
    def _distinct(self) -> FxRate:
        if self.base == self.quote:
            raise ValueError("base and quote currencies must differ")
        return self


class FundamentalFact(BaseModel):
    """One reported fundamental value, stored point-in-time.

    `published_at` is when the figure became publicly known. Analysis as of a
    date may only use facts with `published_at` strictly before that date's
    close.
    """

    model_config = ConfigDict(frozen=True)

    symbol: str = Field(min_length=1, max_length=32)
    metric: str = Field(min_length=1, max_length=64)
    period_end: date
    fiscal_period: str = Field(pattern=r"^(FY|Q[1-4]|H[12])$")
    value: Decimal
    currency: str | None = None
    published_at: datetime
    provenance: Provenance

    @field_validator("currency")
    @classmethod
    def _opt_currency(cls, value: str | None) -> str | None:
        return None if value is None else _currency(value)

    @model_validator(mode="after")
    def _published_after_period(self) -> FundamentalFact:
        if self.published_at.tzinfo is None:
            raise ValueError("published_at must be timezone-aware")
        if self.published_at.date() < self.period_end:
            raise ValueError("published_at cannot be before period_end")
        return self


def utc_now() -> datetime:
    return datetime.now(tz=UTC)
