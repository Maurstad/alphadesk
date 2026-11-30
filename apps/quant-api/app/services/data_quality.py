"""Deterministic data-quality checks for normalized price series.

These checks only detect and report problems. They never repair, interpolate
or invent data. Detected issues are later persisted as `data_quality_events`.
"""

from __future__ import annotations

from collections.abc import Sequence
from datetime import date
from enum import StrEnum

import pandas as pd
from pydantic import BaseModel, ConfigDict

from app.models.market import DailyBar


class IssueSeverity(StrEnum):
    INFO = "info"
    WARNING = "warning"
    ERROR = "error"


class IssueKind(StrEnum):
    EMPTY_SERIES = "empty_series"
    MIXED_SYMBOLS = "mixed_symbols"
    MIXED_CURRENCIES = "mixed_currencies"
    DUPLICATE_DATE = "duplicate_date"
    UNSORTED = "unsorted"
    ZERO_VOLUME = "zero_volume"
    GAP = "gap"


class DataQualityIssue(BaseModel):
    model_config = ConfigDict(frozen=True)

    kind: IssueKind
    severity: IssueSeverity
    message: str
    trade_date: date | None = None


def check_daily_bars(
    bars: Sequence[DailyBar], *, max_gap_calendar_days: int = 7
) -> list[DataQualityIssue]:
    """Return data-quality issues for one instrument's daily bars.

    `max_gap_calendar_days` flags suspicious holes between consecutive bars.
    Exchange holiday calendars are not modelled yet, so gaps are warnings only.
    """
    if not bars:
        return [
            DataQualityIssue(
                kind=IssueKind.EMPTY_SERIES,
                severity=IssueSeverity.ERROR,
                message="No bars returned",
            )
        ]

    frame = pd.DataFrame(
        {
            "symbol": [b.symbol for b in bars],
            "currency": [b.currency for b in bars],
            "trade_date": pd.to_datetime([b.trade_date for b in bars]),
            "volume": [b.volume for b in bars],
        }
    )
    issues: list[DataQualityIssue] = []

    if frame["symbol"].nunique() > 1:
        issues.append(
            DataQualityIssue(
                kind=IssueKind.MIXED_SYMBOLS,
                severity=IssueSeverity.ERROR,
                message="Series contains more than one symbol",
            )
        )
    if frame["currency"].nunique() > 1:
        issues.append(
            DataQualityIssue(
                kind=IssueKind.MIXED_CURRENCIES,
                severity=IssueSeverity.ERROR,
                message="Series contains more than one currency",
            )
        )
    if not frame["trade_date"].is_monotonic_increasing:
        issues.append(
            DataQualityIssue(
                kind=IssueKind.UNSORTED,
                severity=IssueSeverity.WARNING,
                message="Bars are not sorted by trade date",
            )
        )

    for ts in frame.loc[frame["trade_date"].duplicated(), "trade_date"].unique():
        issues.append(
            DataQualityIssue(
                kind=IssueKind.DUPLICATE_DATE,
                severity=IssueSeverity.ERROR,
                message="Duplicate bar for trade date",
                trade_date=pd.Timestamp(ts).date(),
            )
        )

    for ts in frame.loc[frame["volume"] == 0, "trade_date"]:
        issues.append(
            DataQualityIssue(
                kind=IssueKind.ZERO_VOLUME,
                severity=IssueSeverity.WARNING,
                message="Zero traded volume",
                trade_date=pd.Timestamp(ts).date(),
            )
        )

    unique_dates = frame["trade_date"].drop_duplicates().sort_values()
    gaps = unique_dates.diff().dt.days
    for ts, gap in zip(unique_dates, gaps, strict=True):
        if pd.notna(gap) and gap > max_gap_calendar_days:
            issues.append(
                DataQualityIssue(
                    kind=IssueKind.GAP,
                    severity=IssueSeverity.WARNING,
                    message=f"{int(gap)} calendar days since previous bar",
                    trade_date=pd.Timestamp(ts).date(),
                )
            )

    return issues
