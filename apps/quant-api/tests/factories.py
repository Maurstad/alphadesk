"""Test-only builders. Values are synthetic and tagged DEMO_FIXTURE."""

from __future__ import annotations

from datetime import UTC, date, datetime
from decimal import Decimal

from app.models.market import DailyBar, DataSource, Provenance

DEMO_PROVENANCE = Provenance(
    source=DataSource.DEMO_FIXTURE,
    fetched_at=datetime(2000, 1, 1, tzinfo=UTC),
    source_reference="synthetic test fixture - not market data",
)


def demo_bar(
    trade_date: date,
    *,
    symbol: str = "DEMO-A",
    price: str = "10",
    volume: int = 1000,
    currency: str = "USD",
) -> DailyBar:
    p = Decimal(price)
    return DailyBar(
        symbol=symbol,
        trade_date=trade_date,
        open=p,
        high=p,
        low=p,
        close=p,
        volume=volume,
        currency=currency,
        provenance=DEMO_PROVENANCE,
    )
