"""Normalized internal market-data formats.

Every provider adapter must convert its raw payload into these models. Analysis
code depends only on these types, never on a provider's format.
"""

from __future__ import annotations

from datetime import UTC, date, datetime, timedelta
from decimal import Decimal
from enum import StrEnum
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator


class DataSource(StrEnum):
    """Identifies where a record came from. `DEMO_FIXTURE` is never production data."""

    FMP = "fmp"
    EODHD = "eodhd"
    SEC_EDGAR = "sec_edgar"
    FX_PROVIDER = "fx_provider"
    MANUAL = "manual"
    DERIVED = "derived"
    DEMO_FIXTURE = "demo_fixture"


class AvailabilityPrecision(StrEnum):
    """How precisely the moment a record became public is known.

    `exact_timestamp`: stated by the source to the second (e.g. SEC acceptance time).
    `date_only`: the source states only a date. `first_observed`: AlphaDesk's first
    retrieval time. `reconstructed`: derived from other evidence. `unknown`: not known.
    Persisted only after the Stage 2 migration; carried on the model until then.
    """

    EXACT_TIMESTAMP = "exact_timestamp"
    DATE_ONLY = "date_only"
    FIRST_OBSERVED = "first_observed"
    RECONSTRUCTED = "reconstructed"
    UNKNOWN = "unknown"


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


def _utc(value: datetime, name: str) -> datetime:
    if value.tzinfo is None:
        raise ValueError(f"{name} must be timezone-aware")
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


FxRateType = Literal["close", "fixing", "mid"]


class FxRate(BaseModel):
    """Exchange rate: 1 unit of `base` = `rate` units of `quote` on `rate_date`.

    `observed_at` is when the rate was determined; `available_at` is when it became
    public. Point-in-time lookups use `available_at` only. Mirrors `fx_rates`.
    """

    model_config = ConfigDict(frozen=True)

    base: str
    quote: str
    rate_date: date
    rate_type: FxRateType
    rate: Decimal = Field(gt=0)
    observed_at: datetime
    available_at: datetime
    availability_precision: AvailabilityPrecision
    provenance: Provenance

    _check_base = field_validator("base")(_currency)
    _check_quote = field_validator("quote")(_currency)

    @field_validator("observed_at", "available_at")
    @classmethod
    def _tz_aware(cls, value: datetime) -> datetime:
        return _utc(value, "timestamp")

    @model_validator(mode="after")
    def _consistent(self) -> FxRate:
        if self.base == self.quote:
            raise ValueError("base and quote currencies must differ")
        one_day = timedelta(days=1)
        if not self.rate_date - one_day <= self.observed_at.date() <= self.rate_date + one_day:
            raise ValueError("observed_at must fall within one day of rate_date")
        if self.available_at < self.observed_at:
            raise ValueError("available_at cannot be before observed_at")
        return self


FiscalPeriod = Literal["FY", "Q1", "Q2", "Q3", "Q4", "H1", "H2"]
Statement = Literal["income", "balance", "cash_flow", "per_share", "other"]


class FundamentalFact(BaseModel):
    """One reported fundamental value, stored point-in-time. Mirrors `fundamentals`.

    Timestamps have one meaning each:

    - `published_at`: when the value became publicly available to the market. The only
      timestamp point-in-time analysis may use (for SEC EDGAR: the filing's acceptance
      time). Analysis as of a date may only use facts published before that date's close.
    - `filed_at`: the regulatory filing timestamp as reported by the source. Informational
      only; never used to decide availability. Optional.

    `period_start` / `period_end` describe the fiscal period, never availability.
    """

    model_config = ConfigDict(frozen=True)

    symbol: str = Field(min_length=1, max_length=32)
    metric: str = Field(pattern=r"^[a-z][a-z0-9_]{1,63}$")
    statement: Statement
    fiscal_year: int = Field(ge=1900, le=2200)
    fiscal_period: FiscalPeriod
    period_start: date | None = None
    period_end: date
    value: Decimal
    currency: str | None = None
    published_at: datetime
    filed_at: datetime | None = None
    availability_precision: AvailabilityPrecision
    provenance: Provenance

    @field_validator("currency")
    @classmethod
    def _opt_currency(cls, value: str | None) -> str | None:
        return None if value is None else _currency(value)

    @field_validator("published_at")
    @classmethod
    def _published_tz(cls, value: datetime) -> datetime:
        return _utc(value, "published_at")

    @field_validator("filed_at")
    @classmethod
    def _filed_tz(cls, value: datetime | None) -> datetime | None:
        return None if value is None else _utc(value, "filed_at")

    @model_validator(mode="after")
    def _consistent(self) -> FundamentalFact:
        if self.published_at.date() < self.period_end:
            raise ValueError("published_at cannot be before period_end")
        if self.period_start is not None and self.period_start > self.period_end:
            raise ValueError("period_start must not be after period_end")
        if self.filed_at is not None and self.filed_at > self.published_at + timedelta(days=1):
            raise ValueError("filed_at cannot be more than one day after published_at")
        return self


class TradingDay(BaseModel):
    """One exchange calendar day. Mirrors `exchange_trading_days`.

    `session_close_at` is the UTC close of the session (including early closes) and is
    required on open days and absent on closed days.
    """

    model_config = ConfigDict(frozen=True)

    mic: str = Field(pattern=r"^[A-Z0-9]{4}$")
    trade_date: date
    is_open: bool
    is_early_close: bool = False
    session_close_at: datetime | None = None
    source_reference: str = Field(min_length=1, max_length=500)
    provenance: Provenance

    @field_validator("session_close_at")
    @classmethod
    def _close_tz(cls, value: datetime | None) -> datetime | None:
        return None if value is None else _utc(value, "session_close_at")

    @model_validator(mode="after")
    def _consistent(self) -> TradingDay:
        if self.is_open:
            if self.session_close_at is None:
                raise ValueError("an open day needs session_close_at")
            close_day = self.session_close_at.date()
            if not self.trade_date <= close_day <= self.trade_date + timedelta(days=1):
                raise ValueError("session_close_at must fall on trade_date or the next day")
        elif self.session_close_at is not None or self.is_early_close:
            raise ValueError("a closed day has no close time and no early close")
        return self


def utc_now() -> datetime:
    return datetime.now(tz=UTC)
