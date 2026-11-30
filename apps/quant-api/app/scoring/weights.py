"""Composite score weights from the product specification.

Weights are versioned configuration, not code constants scattered across the
engine. Changing them requires a new model version and a DECISION_LOG entry.
"""

from __future__ import annotations

from decimal import Decimal
from types import MappingProxyType

from app.scoring.base import ScoreModuleKey

COMPOSITE_MODEL_VERSION = "composite-v0-spec"

COMPOSITE_WEIGHTS: MappingProxyType[ScoreModuleKey, Decimal] = MappingProxyType(
    {
        ScoreModuleKey.TREND: Decimal("0.25"),
        ScoreModuleKey.MOMENTUM: Decimal("0.25"),
        ScoreModuleKey.RELATIVE_STRENGTH: Decimal("0.20"),
        ScoreModuleKey.FUNDAMENTAL_QUALITY: Decimal("0.15"),
        ScoreModuleKey.VOLUME: Decimal("0.10"),
        ScoreModuleKey.RISK_QUALITY: Decimal("0.05"),
    }
)

MODULE_LABELS: MappingProxyType[ScoreModuleKey, str] = MappingProxyType(
    {
        ScoreModuleKey.TREND: "Trend",
        ScoreModuleKey.MOMENTUM: "Momentum",
        ScoreModuleKey.RELATIVE_STRENGTH: "Relative Strength",
        ScoreModuleKey.FUNDAMENTAL_QUALITY: "Fundamental Quality",
        ScoreModuleKey.VOLUME: "Volume",
        ScoreModuleKey.RISK_QUALITY: "Risk Quality",
    }
)


def validate_weights(weights: MappingProxyType[ScoreModuleKey, Decimal]) -> None:
    """Raise ValueError unless weights cover every module, are positive and sum to 1."""
    if set(weights) != set(ScoreModuleKey):
        raise ValueError("weights must cover every scoring module exactly once")
    if any(w <= 0 for w in weights.values()):
        raise ValueError("weights must be positive")
    if sum(weights.values()) != Decimal("1"):
        raise ValueError("weights must sum to exactly 1")


validate_weights(COMPOSITE_WEIGHTS)
