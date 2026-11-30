from __future__ import annotations

from decimal import Decimal
from typing import Annotated

from fastapi import APIRouter, Query

from app.core.errors import AppError
from app.schemas.scoring import ScoringModelResponse, ScoringModuleDefinition
from app.scoring.base import ScoreModuleKey
from app.scoring.weights import (
    COMPOSITE_MODEL_VERSION,
    FUNDAMENTAL_WEIGHT_DEFAULT,
    FUNDAMENTAL_WEIGHT_MAX,
    FUNDAMENTAL_WEIGHT_MIN,
    MODULE_LABELS,
    composite_weights,
)

router = APIRouter(prefix="/v1/models", tags=["models"])


class InvalidWeightError(AppError):
    status_code = 422
    code = "invalid_weight"


@router.get("/scoring", response_model=ScoringModelResponse)
def scoring_model(
    fundamental_weight: Annotated[
        Decimal,
        Query(
            ge=FUNDAMENTAL_WEIGHT_MIN,
            le=FUNDAMENTAL_WEIGHT_MAX,
            description="Fundamental Quality weight as a fraction (0 to 0.50, step 0.01).",
        ),
    ] = FUNDAMENTAL_WEIGHT_DEFAULT,
) -> ScoringModelResponse:
    """Describe the composite scoring model. No scores are computed in Phase 1."""
    try:
        weights = composite_weights(fundamental_weight)
    except ValueError as exc:
        raise InvalidWeightError(str(exc)) from exc
    return ScoringModelResponse(
        model_version=COMPOSITE_MODEL_VERSION,
        fundamental_weight=weights[ScoreModuleKey.FUNDAMENTAL_QUALITY],
        fundamental_weight_default=FUNDAMENTAL_WEIGHT_DEFAULT,
        fundamental_weight_min=FUNDAMENTAL_WEIGHT_MIN,
        fundamental_weight_max=FUNDAMENTAL_WEIGHT_MAX,
        modules=[
            ScoringModuleDefinition(
                key=key, label=MODULE_LABELS[key], weight=weight, status="not_implemented"
            )
            for key, weight in weights.items()
        ],
    )
