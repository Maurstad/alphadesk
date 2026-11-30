"""Interfaces for the six AlphaDesk scoring modules.

Phase 1 defines contracts only. Implementations arrive in later phases, each
with documentation in docs/QUANT_MODELS.md, deterministic tests and a new
`model_versions` entry.

Separation of concerns (product rule): a score measures stock *quality and
attractiveness*. It is not an entry-timing decision, not a portfolio-risk
decision and never by itself a trade decision.
"""

from __future__ import annotations

from datetime import date
from decimal import Decimal
from enum import StrEnum
from typing import Protocol, runtime_checkable

from pydantic import BaseModel, ConfigDict, Field


class ScoreModuleKey(StrEnum):
    TREND = "trend"
    MOMENTUM = "momentum"
    RELATIVE_STRENGTH = "relative_strength"
    FUNDAMENTAL_QUALITY = "fundamental_quality"
    VOLUME = "volume"
    RISK_QUALITY = "risk_quality"


class ModuleScore(BaseModel):
    """Output of one scoring module for one instrument on one date.

    `value` is on a 0-100 scale. `None` means the score could not be computed
    (for example missing data); it must never be replaced with a default.
    """

    model_config = ConfigDict(frozen=True)

    module: ScoreModuleKey
    instrument_id: str
    as_of_date: date
    value: Decimal | None = Field(default=None, ge=0, le=100)
    model_version: str
    missing_inputs: list[str] = Field(default_factory=list)


@runtime_checkable
class ScoreModule(Protocol):
    """Contract every scoring module must satisfy.

    Implementations must:
    - be pure and deterministic for the same inputs and model version;
    - only use data available at the close of `as_of_date` (no look-ahead);
    - return `value=None` with `missing_inputs` when data is insufficient.
    """

    key: ScoreModuleKey
    model_version: str

    def score(self, instrument_id: str, as_of_date: date) -> ModuleScore: ...
