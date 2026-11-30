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
    """Raise ValueError unless weights cover every module, are non-negative and sum to 1.

    A weight of 0 switches a module off (only Fundamental Quality can be set to 0 by the owner).
    """
    if set(weights) != set(ScoreModuleKey):
        raise ValueError("weights must cover every scoring module exactly once")
    if any(w < 0 for w in weights.values()):
        raise ValueError("weights must not be negative")
    if sum(weights.values()) != Decimal("1"):
        raise ValueError("weights must sum to exactly 1")


validate_weights(COMPOSITE_WEIGHTS)


# --- Owner-adjustable Fundamental Quality weight (DECISION_LOG D-017) -------------------
# The owner chooses how much Fundamental Quality counts. The other five modules keep their
# relative proportions and are scaled so all weights still sum to exactly 1.

FUNDAMENTAL_WEIGHT_DEFAULT = COMPOSITE_WEIGHTS[ScoreModuleKey.FUNDAMENTAL_QUALITY]
FUNDAMENTAL_WEIGHT_MIN = Decimal("0")
FUNDAMENTAL_WEIGHT_MAX = Decimal("0.50")
_WEIGHT_STEP = Decimal("0.01")
_PRECISION = Decimal("0.000001")


def composite_weights(
    fundamental_weight: Decimal = FUNDAMENTAL_WEIGHT_DEFAULT,
) -> MappingProxyType[ScoreModuleKey, Decimal]:
    """Return composite weights with the given Fundamental Quality weight.

    Deterministic: other weights are scaled by (1 - f) / (1 - default), rounded half-even to
    6 decimals, and any rounding residual is assigned to Trend so the total is exactly 1.
    `fundamental_weight` must be in [0, 0.50] in steps of 0.01.
    """
    f = Decimal(fundamental_weight)
    if not FUNDAMENTAL_WEIGHT_MIN <= f <= FUNDAMENTAL_WEIGHT_MAX:
        raise ValueError("fundamental_weight must be between 0 and 0.50")
    if f % _WEIGHT_STEP != 0:
        raise ValueError("fundamental_weight must be a whole percentage (step 0.01)")
    if f == FUNDAMENTAL_WEIGHT_DEFAULT:
        return COMPOSITE_WEIGHTS

    scale = (Decimal(1) - f) / (Decimal(1) - FUNDAMENTAL_WEIGHT_DEFAULT)
    weights: dict[ScoreModuleKey, Decimal] = {}
    for key, base in COMPOSITE_WEIGHTS.items():
        if key is ScoreModuleKey.FUNDAMENTAL_QUALITY:
            weights[key] = f
        else:
            weights[key] = (base * scale).quantize(_PRECISION)
    weights[ScoreModuleKey.TREND] += Decimal(1) - sum(weights.values())
    result = MappingProxyType(weights)
    validate_weights(result)
    return result
