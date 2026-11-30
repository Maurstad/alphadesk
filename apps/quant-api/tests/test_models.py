from __future__ import annotations

from datetime import UTC, date, datetime
from decimal import Decimal

import pytest
from pydantic import ValidationError

from app.models.market import DailyBar, DataSource, FundamentalFact, FxRate, Provenance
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


def test_fx_rate_rules() -> None:
    rate = FxRate(
        base="usd",
        quote="nok",
        rate_date=date(2000, 1, 3),
        rate=Decimal("1"),
        provenance=DEMO_PROVENANCE,
    )
    assert (rate.base, rate.quote) == ("USD", "NOK")
    with pytest.raises(ValidationError):
        FxRate(
            base="NOK",
            quote="NOK",
            rate_date=date(2000, 1, 3),
            rate=Decimal("1"),
            provenance=DEMO_PROVENANCE,
        )


def test_fundamental_fact_cannot_be_published_before_period_end() -> None:
    with pytest.raises(ValidationError):
        FundamentalFact(
            symbol="DEMO-A",
            metric="revenue",
            period_end=date(2000, 3, 31),
            fiscal_period="Q1",
            value=Decimal("1"),
            published_at=datetime(2000, 3, 1, tzinfo=UTC),
            provenance=DEMO_PROVENANCE,
        )
