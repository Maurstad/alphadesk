from __future__ import annotations

from datetime import date

from app.services.data_quality import IssueKind, IssueSeverity, check_daily_bars
from tests.factories import demo_bar


def kinds(bars: list) -> list[IssueKind]:  # type: ignore[type-arg]
    return [i.kind for i in check_daily_bars(bars)]


def test_empty_series_is_error() -> None:
    issues = check_daily_bars([])
    assert len(issues) == 1
    assert issues[0].kind is IssueKind.EMPTY_SERIES
    assert issues[0].severity is IssueSeverity.ERROR


def test_clean_series_has_no_issues() -> None:
    bars = [demo_bar(date(2000, 1, d)) for d in (3, 4, 5, 6, 7)]
    assert check_daily_bars(bars) == []


def test_detects_duplicates_unsorted_and_zero_volume() -> None:
    bars = [
        demo_bar(date(2000, 1, 4)),
        demo_bar(date(2000, 1, 3)),
        demo_bar(date(2000, 1, 4), volume=0),
    ]
    found = kinds(bars)
    assert IssueKind.DUPLICATE_DATE in found
    assert IssueKind.UNSORTED in found
    assert IssueKind.ZERO_VOLUME in found


def test_detects_gap() -> None:
    issues = check_daily_bars([demo_bar(date(2000, 1, 3)), demo_bar(date(2000, 1, 20))])
    gap = [i for i in issues if i.kind is IssueKind.GAP]
    assert len(gap) == 1
    assert gap[0].trade_date == date(2000, 1, 20)


def test_detects_mixed_symbol_and_currency() -> None:
    found = kinds(
        [demo_bar(date(2000, 1, 3)), demo_bar(date(2000, 1, 4), symbol="DEMO-B", currency="EUR")]
    )
    assert IssueKind.MIXED_SYMBOLS in found
    assert IssueKind.MIXED_CURRENCIES in found


def test_is_deterministic() -> None:
    bars = [demo_bar(date(2000, 1, 3)), demo_bar(date(2000, 1, 20), volume=0)]
    assert check_daily_bars(bars) == check_daily_bars(list(bars))
