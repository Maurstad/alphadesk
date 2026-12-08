from __future__ import annotations

from datetime import UTC, date, datetime, timedelta, timezone
from decimal import Decimal

import pytest
from pydantic import ValidationError

from app.models.market import (
    AvailabilityPrecision,
    DailyBar,
    DataSource,
    FundamentalFact,
    FxRate,
    Provenance,
    TradingDay,
)
from tests.factories import DEMO_PROVENANCE, demo_bar


def test_valid_bar() -> None:
    bar = demo_bar(date(2000, 1, 3), currency="usd")
    assert bar.currency == "USD"
    assert bar.provenance.source is DataSource.DEMO_FIXTURE


@pytest.mark.parametrize(
    ("o", "h", "low", "c"),
    [
        ("10", "9", "11", "10"),  # high < low
        ("12", "11", "9", "10"),  # open above high
        ("10", "11", "9", "8"),  # close below low
    ],
)
def test_bar_rejects_inconsistent_ohlc(o: str, h: str, low: str, c: str) -> None:
    with pytest.raises(ValidationError):
        DailyBar(
            symbol="DEMO-A",
            trade_date=date(2000, 1, 3),
            open=Decimal(o),
            high=Decimal(h),
            low=Decimal(low),
            close=Decimal(c),
            volume=1,
            currency="USD",
            provenance=DEMO_PROVENANCE,
        )


def test_bar_rejects_non_positive_price_and_negative_volume() -> None:
    with pytest.raises(ValidationError):
        demo_bar(date(2000, 1, 3), price="0")
    with pytest.raises(ValidationError):
        demo_bar(date(2000, 1, 3), volume=-1)


def test_provenance_requires_timezone() -> None:
    with pytest.raises(ValidationError):
        Provenance(source=DataSource.EODHD, fetched_at=datetime(2000, 1, 1))  # noqa: DTZ001


def _fx(**overrides: object) -> FxRate:
    values: dict[str, object] = {
        "base": "usd",
        "quote": "nok",
        "rate_date": date(2000, 1, 3),
        "rate_type": "mid",
        "rate": Decimal("10"),
        "observed_at": datetime(2000, 1, 3, 13, 15, tzinfo=UTC),
        "available_at": datetime(2000, 1, 3, 15, 0, tzinfo=UTC),
        "availability_precision": AvailabilityPrecision.EXACT_TIMESTAMP,
        "provenance": DEMO_PROVENANCE,
    }
    values.update(overrides)
    return FxRate.model_validate(values)


def test_fx_rate_rules() -> None:
    rate = _fx()
    assert (rate.base, rate.quote) == ("USD", "NOK")
    assert rate.available_at >= rate.observed_at
    with pytest.raises(ValidationError):
        _fx(base="NOK")


def test_fx_rate_availability_rules() -> None:
    with pytest.raises(ValidationError, match="available_at"):
        _fx(available_at=datetime(2000, 1, 3, 13, 0, tzinfo=UTC))
    with pytest.raises(ValidationError, match="one day"):
        _fx(
            observed_at=datetime(2000, 1, 5, 13, 0, tzinfo=UTC),
            available_at=datetime(2000, 1, 5, 14, 0, tzinfo=UTC),
        )
    with pytest.raises(ValidationError, match="timezone"):
        _fx(observed_at=datetime(2000, 1, 3, 13, 0))  # noqa: DTZ001
    with pytest.raises(ValidationError):
        _fx(rate_type="spot")
    with pytest.raises(ValidationError):
        _fx(rate=Decimal("0"))


def test_fx_rate_timestamps_are_normalised_to_utc() -> None:
    plus_one = timezone(timedelta(hours=1))
    rate = _fx(
        observed_at=datetime(2000, 1, 3, 14, 15, tzinfo=plus_one),
        available_at=datetime(2000, 1, 3, 16, 0, tzinfo=plus_one),
    )
    assert rate.observed_at == datetime(2000, 1, 3, 13, 15, tzinfo=UTC)


def _fact(**overrides: object) -> FundamentalFact:
    values: dict[str, object] = {
        "symbol": "DEMO-A",
        "metric": "revenue",
        "statement": "income",
        "fiscal_year": 2000,
        "fiscal_period": "Q1",
        "period_start": date(2000, 1, 1),
        "period_end": date(2000, 3, 31),
        "value": Decimal("1000"),
        "currency": "usd",
        "published_at": datetime(2000, 5, 1, 21, 5, tzinfo=UTC),
        "filed_at": datetime(2000, 5, 1, 21, 5, tzinfo=UTC),
        "availability_precision": AvailabilityPrecision.EXACT_TIMESTAMP,
        "provenance": DEMO_PROVENANCE,
    }
    values.update(overrides)
    return FundamentalFact.model_validate(values)


def test_fundamental_fact_valid() -> None:
    fact = _fact()
    assert fact.currency == "USD"
    assert fact.published_at.tzinfo is UTC


def test_fundamental_fact_cannot_be_published_before_period_end() -> None:
    with pytest.raises(ValidationError, match="period_end"):
        _fact(published_at=datetime(2000, 3, 1, tzinfo=UTC), filed_at=None)


def test_fundamental_fact_keeps_filing_time_separate_from_availability() -> None:
    fact = _fact(filed_at=None)
    assert fact.filed_at is None
    with pytest.raises(ValidationError, match="filed_at"):
        _fact(filed_at=datetime(2000, 5, 3, tzinfo=UTC))
    with pytest.raises(ValidationError, match="timezone"):
        _fact(published_at=datetime(2000, 5, 1))  # noqa: DTZ001


def test_fundamental_fact_field_rules() -> None:
    with pytest.raises(ValidationError):
        _fact(period_start=date(2000, 4, 1))
    with pytest.raises(ValidationError):
        _fact(metric="Revenue")
    with pytest.raises(ValidationError):
        _fact(fiscal_period="Q5")
    with pytest.raises(ValidationError):
        _fact(statement="notes")
    with pytest.raises(ValidationError):
        _fact(fiscal_year=1800)


def _day(**overrides: object) -> TradingDay:
    values: dict[str, object] = {
        "mic": "XNYS",
        "trade_date": date(2000, 11, 24),
        "is_open": True,
        "is_early_close": True,
        "session_close_at": datetime(2000, 11, 24, 18, 0, tzinfo=UTC),
        "source_reference": "https://example.invalid/synthetic-notice",
        "provenance": DEMO_PROVENANCE,
    }
    values.update(overrides)
    return TradingDay.model_validate(values)


def test_trading_day_rules() -> None:
    assert _day().session_close_at == datetime(2000, 11, 24, 18, 0, tzinfo=UTC)
    closed = _day(is_open=False, is_early_close=False, session_close_at=None)
    assert closed.session_close_at is None
    with pytest.raises(ValidationError, match="open day"):
        _day(session_close_at=None)
    with pytest.raises(ValidationError, match="closed day"):
        _day(is_open=False, is_early_close=False)
    with pytest.raises(ValidationError, match="closed day"):
        _day(is_open=False, session_close_at=None)
    with pytest.raises(ValidationError, match="next day"):
        _day(session_close_at=datetime(2000, 11, 26, 1, 0, tzinfo=UTC))
    with pytest.raises(ValidationError):
        _day(mic="nyse")


def test_data_source_matches_database_domain() -> None:
    database_domain = {"fmp", "eodhd", "sec_edgar", "fx_provider", "manual", "derived"}
    assert {s.value for s in DataSource} - {"demo_fixture"} == database_domain
